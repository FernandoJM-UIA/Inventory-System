import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:inventory_ibero/features/assets/domain/entities/bulk_status_result.dart';
import 'package:inventory_ibero/features/users/domain/entities/user.dart';
import 'package:inventory_ibero/features/users/presentation/controllers/user_controller.dart';
import 'package:inventory_ibero/features/users/presentation/providers/user_providers.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/scan_result.dart';
import '../controllers/asset_controller.dart';
import '../providers/asset_providers.dart';
import '../../../../core/services/scanner_service.dart';

import '../../../../core/auth/app_permissions.dart';
import '../../../../core/presentation/widgets/permission_gate.dart';

// Action type enum
enum AssetBulkAction { assign, available, maintenance, lost }

extension AssetBulkActionExt on AssetBulkAction {
  String get label {
    switch (this) {
      case AssetBulkAction.assign: return 'Assign';
      case AssetBulkAction.available: return 'Available';
      case AssetBulkAction.maintenance: return 'Maintenance';
      case AssetBulkAction.lost: return 'Lost';
    }
  }

  String get apiStatus {
    switch (this) {
      case AssetBulkAction.assign: return 'assigned';
      case AssetBulkAction.available: return 'available';
      case AssetBulkAction.maintenance: return 'maintenance';
      case AssetBulkAction.lost: return 'lost';
    }
  }

  IconData get icon {
    switch (this) {
      case AssetBulkAction.assign: return Icons.person_add_alt_1_outlined;
      case AssetBulkAction.available: return Icons.check_circle_outline;
      case AssetBulkAction.maintenance: return Icons.build_outlined;
      case AssetBulkAction.lost: return Icons.help_outline;
    }
  }

  Color get color {
    switch (this) {
      case AssetBulkAction.assign: return const Color(0xFFE53935);
      case AssetBulkAction.available: return Colors.green;
      case AssetBulkAction.maintenance: return Colors.orange;
      case AssetBulkAction.lost: return Colors.blueGrey;
    }
  }

  /// Valid source statuses for this action, matching the backend transition matrix.
  Set<AssetStatus> get validSourceStatuses {
    switch (this) {
      case AssetBulkAction.assign:
        return {AssetStatus.available};
      case AssetBulkAction.available:
        return {AssetStatus.assigned, AssetStatus.maintenance, AssetStatus.lost};
      case AssetBulkAction.maintenance:
        return {AssetStatus.available, AssetStatus.assigned};
      case AssetBulkAction.lost:
        return {AssetStatus.available, AssetStatus.assigned, AssetStatus.maintenance};
    }
  }

  String get emptyStateMessage {
    switch (this) {
      case AssetBulkAction.assign:
        return 'No available assets to assign.';
      case AssetBulkAction.available:
        return 'No assigned, maintenance, or lost assets to return.';
      case AssetBulkAction.maintenance:
        return 'No available or assigned assets to send to maintenance.';
      case AssetBulkAction.lost:
        return 'No assets eligible to mark as lost.';
    }
  }
}

class AssetActionScreen extends ConsumerStatefulWidget {
  const AssetActionScreen({super.key});

  @override
  ConsumerState<AssetActionScreen> createState() => _AssetActionScreenState();
}

class _AssetActionScreenState extends ConsumerState<AssetActionScreen> {
  final _formKey = GlobalKey<FormState>();
  final Set<String> _selectedAssetIds = {};
  final _searchController = TextEditingController();
  final _notesController = TextEditingController();
  String? _selectedUserId;
  DateTime? _deadlineDate;
  bool _isSubmitting = false;
  AssetBulkAction _selectedAction = AssetBulkAction.assign;
  String _assetSearch = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(userControllerProvider.notifier).fetchUsers();
      ref.read(assetControllerProvider.notifier).loadAssets();
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFFE53935),
            onPrimary: Colors.white,
            onSurface: Colors.black,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _deadlineDate = picked);
  }

  Future<void> _scanAsset() async {
    final code = await ScannerService().scanBarcode(context);
    if (code == null || !mounted) return;

    // Show loading indicator during backend lookup
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(children: [
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
          SizedBox(width: 12),
          Text('Resolving asset...'),
        ]),
        duration: Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
      ),
    );

    final result = await ref.read(assetControllerProvider.notifier).scanAsset(code);

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    switch (result.status) {
      case ScanStatus.restricted:
        _showToast('Access denied: You cannot view this asset.', isError: true);
        return;
      case ScanStatus.notFound:
        _showToast('Asset not found: $code', isError: true);
        return;
      case ScanStatus.authorized:
        final asset = result.asset!;

        // 1. Duplicate prevention
        if (_selectedAssetIds.contains(asset.id)) {
          _showToast('${asset.name} is already in the list.');
          return;
        }

        // 2. Validate the asset's current status against the selected action
        if (!_selectedAction.validSourceStatuses.contains(asset.status)) {
          _showToast(
            'Cannot ${_selectedAction.label.toLowerCase()} "${asset.name}": '
            'it is currently ${asset.status.name}.',
            isError: true,
          );
          return;
        }

        // 3. Add to selection
        setState(() => _selectedAssetIds.add(asset.id));
        _showToast('Added ${asset.name}', isSuccess: true);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAssetIds.isEmpty) {
      _showToast('Please select at least one asset', isError: true);
      return;
    }
    if (_selectedAction == AssetBulkAction.assign && _selectedUserId == null) {
      _showToast('Please select a user to assign to', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await ref.read(assetControllerProvider.notifier).bulkUpdateStatus(
        assetIds: _selectedAssetIds.toList(),
        status: _selectedAction.apiStatus,
        assignedTo: _selectedAction == AssetBulkAction.assign ? _selectedUserId : null,
        returnDeadline: _deadlineDate != null
            ? DateFormat('yyyy-MM-dd').format(_deadlineDate!)
            : null,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      if (mounted) {
        _handleResult(result);
        if (result.processed > 0) {
          setState(() {
            _selectedAssetIds.clear();
            _selectedUserId = null;
            _deadlineDate = null;
            _notesController.clear();
            _searchController.clear();
            _assetSearch = '';
          });
        }
      }
    } catch (e) {
      if (mounted) _showToast('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _handleResult(BulkStatusResult result) {
    if (result.failed == 0) {
      _showToast('${result.processed} assets updated successfully', isSuccess: true);
      return;
    }
    // Partial failure — show dialog
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange),
          const SizedBox(width: 8),
          const Text('Partial Success'),
        ]),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${result.processed} succeeded, ${result.failed} failed.'),
              const SizedBox(height: 12),
              ...result.results
                  .where((r) => r.status == 'failed')
                  .map((r) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.cancel, color: Colors.red, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                r.reason ?? 'Unknown error',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showToast(String message, {bool isSuccess = false, bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(
          isSuccess ? Icons.check_circle : (isError ? Icons.error : Icons.info),
          color: Colors.white,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(message)),
      ]),
      backgroundColor: isSuccess ? Colors.green : (isError ? const Color(0xFFE53935) : Colors.black87),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final assetState = ref.watch(assetControllerProvider);
    final userState = ref.watch(userControllerProvider);
    final actionColor = _selectedAction.color;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Asset Actions', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Action Selector ───────────────────────────────────
                    _buildSectionTitle('Select Action'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Row(
                        children: AssetBulkAction.values.map((action) {
                          final isSelected = _selectedAction == action;
                          final permissions = action == AssetBulkAction.assign
                              ? const [AppPermissions.userAssign]
                              : const [AppPermissions.assetChangeStatus];

                          return Expanded(
                            child: DisabledActionWrapper(
                              permissions: permissions,
                              child: GestureDetector(
                                onTap: () => setState(() {
                                  _selectedAction = action;
                                  _selectedAssetIds.clear();
                                }),
                                child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.all(2),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: isSelected ? action.color.withValues(alpha: 0.12) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: isSelected ? Border.all(color: action.color.withValues(alpha: 0.4)) : null,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(action.icon, color: isSelected ? action.color : Colors.grey, size: 20),
                                    const SizedBox(height: 4),
                                    Text(
                                      action.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        color: isSelected ? action.color : Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── User Selector (assign only) ───────────────────────
                    if (_selectedAction == AssetBulkAction.assign) ...[
                      _buildSectionTitle('Select User'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: userState is UserLoaded
                            ? GestureDetector(
                                onTap: () => showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (context) => Padding(
                                    padding: EdgeInsets.only(
                                      bottom: MediaQuery.of(context).viewInsets.bottom,
                                      top: MediaQuery.of(context).padding.top + 40,
                                    ),
                                    child: _UserSelectionModal(
                                      users: userState.users,
                                      selectedUserId: _selectedUserId,
                                      onSelect: (val) => setState(() => _selectedUserId = val),
                                    ),
                                  ),
                                ),
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    prefixIcon: Container(
                                      margin: const EdgeInsets.only(right: 12),
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), shape: BoxShape.circle),
                                      child: const Icon(Icons.person, color: Colors.blue),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                  ),
                                  child: (() {
                                    final selectedUser = _selectedUserId != null
                                        ? userState.users.where((u) => u.id == _selectedUserId).firstOrNull
                                        : null;
                                    return Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            selectedUser?.fullName ?? 'Choose a user...',
                                            style: TextStyle(
                                              fontWeight: selectedUser != null ? FontWeight.w500 : FontWeight.normal,
                                              color: selectedUser != null ? Colors.black87 : Colors.grey[600],
                                              fontSize: 16,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                                      ],
                                    );
                                  })()
                                ),
                              )
                            : userState is UserLoading
                                ? const Center(child: CircularProgressIndicator())
                                : const Text('Error loading users'),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // ── Asset Selection ───────────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Select Assets'),
                        TextButton.icon(
                          onPressed: _scanAsset,
                          icon: const Icon(Icons.qr_code_scanner, size: 18),
                          label: const Text('Scan to Add'),
                          style: TextButton.styleFrom(foregroundColor: actionColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Search bar
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search assets...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      onChanged: (v) => setState(() => _assetSearch = v.toLowerCase()),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: assetState is AssetLoading
                          ? const Padding(padding: EdgeInsets.all(32.0), child: Center(child: CircularProgressIndicator()))
                          : assetState is AssetLoaded
                              ? Builder(builder: (context) {
                                  final filtered = assetState.assets.where((a) {
                                    final matchesTransition = _selectedAction.validSourceStatuses.contains(a.status);
                                    final matchesSearch = _assetSearch.isEmpty ||
                                        a.name.toLowerCase().contains(_assetSearch) ||
                                        a.serialNumber.toLowerCase().contains(_assetSearch) ||
                                        a.uiaNumber.toLowerCase().contains(_assetSearch);
                                    return matchesTransition && matchesSearch;
                                  }).toList();

                                  if (filtered.isEmpty) {
                                    return Padding(
                                      padding: const EdgeInsets.all(32.0),
                                      child: Center(child: Text(_selectedAction.emptyStateMessage)),
                                    );
                                  }

                                  return ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, __) => const Divider(height: 1),
                                    itemBuilder: (_, index) {
                                      final asset = filtered[index];
                                      final isSelected = _selectedAssetIds.contains(asset.id);
                                      return CheckboxListTile(
                                        value: isSelected,
                                        activeColor: actionColor,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        onChanged: (val) => setState(() {
                                          if (val == true) {
                                            _selectedAssetIds.add(asset.id);
                                          } else {
                                            _selectedAssetIds.remove(asset.id);
                                          }
                                        }),
                                        title: Text(asset.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                        subtitle: Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Row(children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(4)),
                                              child: Text(asset.uiaNumber, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              asset.status.name,
                                              style: TextStyle(fontSize: 12, color: Colors.green[600], fontWeight: FontWeight.w500),
                                            ),
                                          ]),
                                        ),
                                        secondary: Container(
                                          width: 48, height: 48,
                                          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: asset.imageUrl.isNotEmpty
                                                ? (asset.imageUrl.startsWith('http')
                                                    ? Image.network(asset.imageUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, color: Colors.grey))
                                                    : Image.file(File(asset.imageUrl), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, color: Colors.grey)))
                                                : const Icon(Icons.inventory_2, color: Colors.grey),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                })
                              : const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('Error loading assets'))),
                    ),
                    const SizedBox(height: 24),

                    // ── Details Card ──────────────────────────────────────
                    _buildSectionTitle(_selectedAction == AssetBulkAction.assign ? 'Assignment Details' : 'Action Details'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Column(children: [
                        if (_selectedAction == AssetBulkAction.assign) ...[
                          InkWell(
                            onTap: () => _selectDate(context),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Return Deadline',
                                prefixIcon: const Icon(Icons.calendar_today_outlined),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
                              ),
                              child: Text(
                                _deadlineDate != null ? DateFormat('MMM d, yyyy').format(_deadlineDate!) : 'Select Date (Optional)',
                                style: TextStyle(color: _deadlineDate != null ? Colors.black87 : Colors.grey[600]),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _notesController,
                          decoration: InputDecoration(
                            labelText: 'Notes (Optional)',
                            prefixIcon: const Icon(Icons.notes_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: actionColor, width: 2)),
                          ),
                          maxLines: 3,
                        ),
                      ]),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: SafeArea(
          child: Row(children: [
            Expanded(
              child: TextButton(
                onPressed: () => setState(() {
                  _selectedAssetIds.clear();
                  _selectedUserId = null;
                  _deadlineDate = null;
                  _notesController.clear();
                  _searchController.clear();
                  _assetSearch = '';
                }),
                style: TextButton.styleFrom(foregroundColor: Colors.grey[600], padding: const EdgeInsets.symmetric(vertical: 16)),
                child: const Text('Clear'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: _selectedAction.color,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(
                        '${_selectedAction.label} ${_selectedAssetIds.length} Asset${_selectedAssetIds.length == 1 ? '' : 's'}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[700], letterSpacing: 0.5),
      ),
    );
  }
}

// ── User Selection Modal (unchanged from original) ─────────────────────────
class _UserSelectionModal extends StatefulWidget {
  final List<User> users;
  final String? selectedUserId;
  final ValueChanged<String> onSelect;

  const _UserSelectionModal({required this.users, this.selectedUserId, required this.onSelect});

  @override
  State<_UserSelectionModal> createState() => _UserSelectionModalState();
}

class _UserSelectionModalState extends State<_UserSelectionModal> {
  final _searchController = TextEditingController();
  List<User> _filteredUsers = [];

  @override
  void initState() {
    super.initState();
    _filteredUsers = widget.users;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filter(String query) {
    setState(() {
      _filteredUsers = query.isEmpty
          ? widget.users
          : widget.users.where((u) => u.fullName.toLowerCase().contains(query.toLowerCase()) || u.email.toLowerCase().contains(query.toLowerCase())).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Select User', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by name or email...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: _filter,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredUsers.length,
              itemBuilder: (context, index) {
                final user = _filteredUsers[index];
                final isSelected = user.id == widget.selectedUserId;
                return ListTile(
                  selected: isSelected,
                  selectedTileColor: Colors.blue.withValues(alpha: 0.05),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey[200],
                    backgroundImage: user.photoUrl != null
                        ? (user.photoUrl!.startsWith('http') ? NetworkImage(user.photoUrl!) : FileImage(File(user.photoUrl!)) as ImageProvider)
                        : null,
                    child: user.photoUrl == null ? Text(user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.grey)) : null,
                  ),
                  title: Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(user.email, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.blue) : null,
                  onTap: () { widget.onSelect(user.id); Navigator.pop(context); },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
