import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:inventory_ibero/features/users/domain/entities/user.dart';
import 'package:inventory_ibero/features/users/presentation/controllers/user_controller.dart';
import 'package:inventory_ibero/features/users/presentation/providers/user_providers.dart';
import '../../domain/entities/asset.dart';
import '../controllers/asset_controller.dart';
import '../providers/asset_providers.dart';
import '../../../../core/services/scanner_service.dart';

class AssetAssignmentScreen extends ConsumerStatefulWidget {
  const AssetAssignmentScreen({super.key});

  @override
  ConsumerState<AssetAssignmentScreen> createState() => _AssetAssignmentScreenState();
}

class _AssetAssignmentScreenState extends ConsumerState<AssetAssignmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final Set<String> _selectedAssetIds = {};
  String? _selectedUserId;
  DateTime? _deadlineDate;
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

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
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFE53935),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _deadlineDate) {
      setState(() {
        _deadlineDate = picked;
      });
    }
  }

  Future<void> _scanAsset() async {
    final code = await ScannerService().scanBarcode(context);
    if (code == null) return;

    final assetState = ref.read(assetControllerProvider);
    if (assetState is! AssetLoaded) return;

    try {
      final asset = assetState.assets.firstWhere(
        (a) => a.id == code || a.serialNumber == code || a.uiaNumber == code,
      );

      if (asset.status != AssetStatus.available) {
        if (mounted) {
          _showToast('Asset is not available: ${asset.status.toString().split('.').last}', isError: true);
        }
        return;
      }

      setState(() {
        _selectedAssetIds.add(asset.id);
      });
      if (mounted) {
        _showToast('Added ${asset.name}', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        _showToast('Asset not found: $code', isError: true);
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAssetIds.isEmpty) {
      if (mounted) {
        _showToast('Please select at least one asset', isError: true);
      }
      return;
    }
    if (_selectedUserId == null) {
      if (mounted) {
        _showToast('Please select a user', isError: true);
      }
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // 1. Assign Assets (Updates Asset Status & History)
      await ref.read(assetControllerProvider.notifier).batchAssignAssets(
            _selectedAssetIds.toList(),
            _selectedUserId!,
            _deadlineDate,
            _notesController.text,
          );

      if (mounted) {
        _showToast('Assets assigned successfully', isSuccess: true);
        setState(() {
          _selectedAssetIds.clear();
          _selectedUserId = null;
          _deadlineDate = null;
          _notesController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        _showToast('Error: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showToast(String message, {bool isSuccess = false, bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : (isError ? Icons.error : Icons.info),
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isSuccess
            ? Colors.green
            : (isError ? const Color(0xFFE53935) : Colors.black87),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assetState = ref.watch(assetControllerProvider);
    final userState = ref.watch(userControllerProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Assign Assets',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
                    // User Selection Card
                    _buildSectionTitle('Select User'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: userState is UserLoaded
                          ? GestureDetector(
                              onTap: () {
                                showModalBottomSheet(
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
                                );
                              },
                              child: InputDecorator(
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  prefixIcon: Container(
                                    margin: const EdgeInsets.only(right: 12),
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.person, color: Colors.blue),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _selectedUserId != null
                                            ? userState.users.firstWhere((u) => u.id == _selectedUserId, orElse: () => userState.users.first).fullName
                                            : 'Choose a user...',
                                        style: TextStyle(
                                          fontWeight: _selectedUserId != null ? FontWeight.w500 : FontWeight.normal,
                                          color: _selectedUserId != null ? Colors.black87 : Colors.grey[600],
                                          fontSize: 16,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                                  ],
                                ),
                              ),
                            )
                          : userState is UserLoading
                              ? const Center(child: CircularProgressIndicator())
                              : const Text('Error loading users'),
                    ),
                    const SizedBox(height: 24),

                    // Asset Selection Card
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle('Select Assets'),
                        TextButton.icon(
                          onPressed: _scanAsset,
                          icon: const Icon(Icons.qr_code_scanner, size: 18),
                          label: const Text('Scan to Add'),
                          style: TextButton.styleFrom(foregroundColor: const Color(0xFFE53935)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          if (assetState is AssetLoading)
                            const Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (assetState is AssetLoaded)
                            Builder(
                              builder: (context) {
                                final availableAssets = assetState.assets
                                    .where((a) => a.status == AssetStatus.available)
                                    .toList();

                                if (availableAssets.isEmpty) {
                                  return const Padding(
                                    padding: EdgeInsets.all(32.0),
                                    child: Center(child: Text('No available assets found.')),
                                  );
                                }

                                return ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: availableAssets.length,
                                  separatorBuilder: (context, index) => const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final asset = availableAssets[index];
                                    final isSelected = _selectedAssetIds.contains(asset.id);
                                    return CheckboxListTile(
                                      value: isSelected,
                                      activeColor: const Color(0xFFE53935),
                                      contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 8),
                                      onChanged: (val) {
                                        setState(() {
                                          if (val == true) {
                                            _selectedAssetIds.add(asset.id);
                                          } else {
                                            _selectedAssetIds.remove(asset.id);
                                          }
                                        });
                                      },
                                      title: Text(
                                        asset.name,
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.grey[100],
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                asset.uiaNumber,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Available',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.green[600],
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      secondary: Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: Colors.grey[100],
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: asset.imageUrl.isNotEmpty
                                              ? (asset.imageUrl.startsWith('http')
                                                  ? Image.network(
                                                      asset.imageUrl,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, color: Colors.grey),
                                                    )
                                                  : Image.file(
                                                      File(asset.imageUrl),
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, color: Colors.grey),
                                                    ))
                                              : const Icon(Icons.inventory_2, color: Colors.grey),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Details Card
                    _buildSectionTitle('Assignment Details'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => _selectDate(context),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Return Deadline',
                                prefixIcon: const Icon(Icons.calendar_today_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                              ),
                              child: Text(
                                _deadlineDate != null
                                    ? DateFormat('MMM d, yyyy').format(_deadlineDate!)
                                    : 'Select Date (Optional)',
                                style: TextStyle(
                                  color: _deadlineDate != null ? Colors.black87 : Colors.grey[600],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _notesController,
                            decoration: InputDecoration(
                              labelText: 'Notes',
                              prefixIcon: const Icon(Icons.notes_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey[300]!),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey[300]!),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFE53935), width: 2),
                              ),
                            ),
                            maxLines: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 100), // Space for bottom bar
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
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedAssetIds.clear();
                      _selectedUserId = null;
                      _deadlineDate = null;
                      _notesController.clear();
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[600],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'Assign ${_selectedAssetIds.length} Assets',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey[700],
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _UserSelectionModal extends StatefulWidget {
  final List<User> users;
  final String? selectedUserId;
  final ValueChanged<String> onSelect;

  const _UserSelectionModal({
    required this.users,
    this.selectedUserId,
    required this.onSelect,
  });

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
      if (query.isEmpty) {
        _filteredUsers = widget.users;
      } else {
        final lowerQuery = query.toLowerCase();
        _filteredUsers = widget.users.where((u) {
          return u.fullName.toLowerCase().contains(lowerQuery) ||
                 u.email.toLowerCase().contains(lowerQuery);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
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
                        ? (user.photoUrl!.startsWith('http')
                            ? NetworkImage(user.photoUrl!)
                            : FileImage(File(user.photoUrl!)) as ImageProvider)
                        : null,
                    child: user.photoUrl == null
                        ? Text(user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.grey))
                        : null,
                  ),
                  title: Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(user.email, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.blue) : null,
                  onTap: () {
                    widget.onSelect(user.id);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

