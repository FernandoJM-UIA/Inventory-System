import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/master_data/presentation/controllers/master_data_controller.dart';
import 'package:inventory_ibero/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:inventory_ibero/features/master_data/domain/entities/master_data.dart';
import 'package:inventory_ibero/features/settings/assets/units/presentation/providers/unit_providers.dart';
import '../../domain/entities/asset.dart';
import '../providers/asset_providers.dart';
import '../controllers/asset_controller.dart';
import 'asset_history_list_screen.dart';
import 'asset_form_screen.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_details_screen.dart';
import '../widgets/asset_action_dialog.dart';
import '../../../../core/presentation/widgets/processing_overlay.dart';

import '../../../../core/services/export_service.dart';
import '../../../../core/auth/authorization_service.dart';
import '../../../../core/auth/app_permissions.dart';
import '../../../../core/presentation/widgets/permission_gate.dart';

class AssetListScreen extends ConsumerStatefulWidget {
  final String? initialSearchQuery;

  const AssetListScreen({super.key, this.initialSearchQuery});

  @override
  ConsumerState<AssetListScreen> createState() => _AssetListScreenState();
}

class _AssetListScreenState extends ConsumerState<AssetListScreen> {
  // Filters
  AssetStatus? _selectedStatus;
  String? _selectedLocationId;
  String? _filterUnitOfMeasure;
  String? _filterSerialNumber;
  String? _filterUiaNumber;
  String? _filterNotes;

  bool _isCardView = true;
  bool _isSortAscending = false;

  final TextEditingController _searchController = TextEditingController();
  
  // Bulk Selection
  bool _isSelectionMode = false;
  final Set<String> _selectedAssetIds = {};
  bool _isProcessing = false;


  @override
  void initState() {
    super.initState();
    if (widget.initialSearchQuery != null) {
      _searchController.text = widget.initialSearchQuery!;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(assetControllerProvider.notifier).loadAssets(
        searchQuery: widget.initialSearchQuery,
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onFilterChanged() {
    ref.read(assetControllerProvider.notifier).loadAssets(
          status: _selectedStatus,
          locationId: _selectedLocationId,
          unitOfMeasure: _filterUnitOfMeasure,
          serialNumber: _filterSerialNumber,
          uiaNumber: _filterUiaNumber,
          notes: _filterNotes,
          searchQuery: _searchController.text,
        );
  }

  void _showAdvancedSearchDialog() {
    // Temporary variables to hold state within the dialog
    String? tempLocationId = _selectedLocationId;
    String? tempUnit = _filterUnitOfMeasure;
    final tempSerialController = TextEditingController(text: _filterSerialNumber);
    final tempUiaController = TextEditingController(text: _filterUiaNumber);
    final tempNotesController = TextEditingController(text: _filterNotes);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Advanced Search'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Consumer(
                builder: (context, ref, child) {
                  final locationsState = ref.watch(masterDataControllerProvider(MasterDataType.building));
                   // Use MasterData for Location (Building)
                  return InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: tempLocationId,
                        isDense: true,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('All')),
                          if (locationsState is MasterDataLoaded)
                            ...locationsState.items.map((l) => DropdownMenuItem(
                                  value: l.id,
                                  child: Text(l.name),
                                )),
                        ],
                        onChanged: (val) {
                          setDialogState(() => tempLocationId = val);
                        },
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Consumer(
                builder: (context, ref, child) {
                  final unitsAsync = ref.watch(unitListControllerProvider);
                  return InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Unit of Measure',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: tempUnit,
                        isDense: true,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('All')),
                           ...unitsAsync.when(
                            data: (units) => units
                                .where((u) => u.isActive)
                                .map((u) => DropdownMenuItem(value: u.name, child: Text(u.name)))
                                .toList(),
                            loading: () => [],
                            error: (_, __) => [],
                          ),
                        ],
                        onChanged: (val) {
                          setDialogState(() => tempUnit = val);
                        },
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: tempUiaController,
                decoration: const InputDecoration(
                  labelText: 'UIA Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.qr_code),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: tempSerialController,
                decoration: const InputDecoration(
                  labelText: 'Serial Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.tag),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: tempNotesController,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                // Clear all
                setState(() {
                  _selectedLocationId = null;
                  _filterUnitOfMeasure = null;
                  _filterSerialNumber = null;
                  _filterUiaNumber = null;
                  _filterNotes = null;
                });
                _onFilterChanged();
                Navigator.pop(context);
              },
              child: const Text('Clear All'),
            ),
            ElevatedButton(
              onPressed: () {
                // Apply filters
                setState(() {
                  _selectedLocationId = tempLocationId;
                  _filterUnitOfMeasure = tempUnit;
                  _filterSerialNumber = tempSerialController.text.trim().isEmpty ? null : tempSerialController.text.trim();
                  _filterUiaNumber = tempUiaController.text.trim().isEmpty ? null : tempUiaController.text.trim();
                  _filterNotes = tempNotesController.text.trim().isEmpty ? null : tempNotesController.text.trim();
                });
                _onFilterChanged();
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                foregroundColor: Colors.white,
              ),
              child: const Text('Apply Filters'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assetState = ref.watch(assetControllerProvider);
    final authService = ref.watch(authorizationServiceProvider);
    final canCreate = authService.can(AppPermissions.assetCreate);
    
    // For legacy logic preservation:
    final isGuest = !authService.isAuthenticated;

    return ProcessingOverlay(
      isVisible: _isProcessing,
      title: 'Processing...',
      messages: const ['Deleting assets...', 'Updating database...', 'Refreshing UI...'],
      child: Scaffold(
        backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: _isSelectionMode 
            ? Text('${_selectedAssetIds.length} Selected')
            : const Text('Assets', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedAssetIds.clear();
                  });
                },
              )
            : null,
        actions: [
          if (_isSelectionMode) ...[
             IconButton(
               icon: const Icon(Icons.select_all),
               tooltip: "Select All",
               onPressed: () {
                  if (assetState is AssetLoaded) {
                     setState(() {
                       final allIds = assetState.assets.map((e) => e.id).toSet();
                       final allSelected = allIds.every((id) => _selectedAssetIds.contains(id));
                       
                       if (allSelected) {
                         // If all are selected, unselect all
                         _selectedAssetIds.clear();
                         _isSelectionMode = false;
                       } else {
                         // Select all
                         _selectedAssetIds.addAll(allIds);
                       }
                     });
                  }
               },
             ),
             PermissionGate(
               permissions: const [AppPermissions.assetDelete],
               child: IconButton(
                 icon: const Icon(Icons.delete, color: Color(0xFFE53935)),
                 onPressed: () {
                   _showBulkDeleteConfirmation(context);
                 },
               ),
             ),
          ]
        ],
      ),
      body: Column(

        children: [
          // Header Controls
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            color: Colors.white,
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search assets...',
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.filter_list),
                      onPressed: _showAdvancedSearchDialog,
                      color: (_selectedLocationId != null || 
                              _filterUnitOfMeasure != null || 
                              _filterSerialNumber != null || 
                              _filterUiaNumber != null || 
                              _filterNotes != null)
                          ? const Color(0xFFE53935)
                          : Colors.grey,
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                  onChanged: (val) {
                    _onFilterChanged();
                  },
                ),
                const SizedBox(height: 12),
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                       Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('All'),
                          selected: _selectedStatus == null,
                          onSelected: (bool selected) {
                            if (selected) {
                              setState(() {
                                _selectedStatus = null;
                              });
                              _onFilterChanged();
                            }
                          },
                          selectedColor: const Color(0xFFE53935).withValues(alpha: 0.2),
                          labelStyle: TextStyle(
                            color: _selectedStatus == null ? const Color(0xFFE53935) : Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                          backgroundColor: Colors.grey[100],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: _selectedStatus == null ? const Color(0xFFE53935) : Colors.transparent,
                            ),
                          ),
                        ),
                      ),
                      ...AssetStatus.values.map((status) {
                         final isSelected = _selectedStatus == status;
                         return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(status.toString().split('.').last.toUpperCase()),
                            selected: isSelected,
                            onSelected: (bool selected) {
                              setState(() {
                                _selectedStatus = selected ? status : null;
                              });
                              _onFilterChanged();
                            },
                             selectedColor: const Color(0xFFE53935).withValues(alpha: 0.2),
                             labelStyle: TextStyle(
                              color: isSelected ? const Color(0xFFE53935) : Colors.black,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            backgroundColor: Colors.grey[100],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected ? const Color(0xFFE53935) : Colors.transparent,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // View Toggle & Export
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: Row(
                        children: [
                          _ViewToggleButton(
                            icon: Icons.grid_view,
                            isSelected: _isCardView,
                            onTap: () => setState(() => _isCardView = true),
                          ),
                          _ViewToggleButton(
                            icon: Icons.table_rows,
                            isSelected: !_isCardView,
                            onTap: () => setState(() => _isCardView = false),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Export Assets'),
                            content: const Text('Choose export format:'),
                            actions: [
                              TextButton(
                                onPressed: () async {
                                  Navigator.pop(context);
                                  final assets = (assetState is AssetLoaded) ? assetState.assets : <Asset>[];
                                  if (assets.isNotEmpty) {
                                    await ExportService().exportAssetsToCsv(assets);
                                  }
                                },
                                child: const Text('CSV'),
                              ),
                              TextButton(
                                onPressed: () async {
                                  Navigator.pop(context);
                                  final assets = (assetState is AssetLoaded) ? assetState.assets : <Asset>[];
                                  if (assets.isNotEmpty) {
                                    await ExportService().exportAssetsToPdf(assets);
                                  }
                                },
                                child: const Text('PDF'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_rounded),
                      tooltip: 'Export',
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _isSortAscending = !_isSortAscending;
                        });
                        ref.read(assetControllerProvider.notifier).sortAssets(_isSortAscending);
                      },
                      icon: Icon(_isSortAscending ? Icons.arrow_upward : Icons.arrow_downward),
                      tooltip: _isSortAscending ? 'Sort Oldest First' : 'Sort Newest First',
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: Builder(
              builder: (context) {
                if (assetState is AssetLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (assetState is AssetError) {
                  return Center(child: Text('Error: ${assetState.message}'));
                } else if (assetState is AssetLoaded) {
                  if (assetState.assets.isEmpty) {
                    return const Center(child: Text('No assets found.'));
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      await ref.read(authorizationServiceProvider).refreshPermissions();
                      await ref.read(assetControllerProvider.notifier).loadAssets();
                    },
                    child: _isCardView
                        ? _buildCardView(assetState.assets)
                        : _buildTableView(assetState.assets),
                  );
                }
                return const SizedBox.shrink();

              },
            ),
          ),
        ],
      ),
      floatingActionButton: PermissionGate(
        permissions: const [AppPermissions.assetCreate],
        child: FloatingActionButton(
          heroTag: 'asset_list_fab',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AssetFormScreen(),
              ),
            );
          },
          backgroundColor: const Color(0xFFE53935),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),

      ),
    );
  }

  Widget _buildCardView(List<Asset> assets) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: assets.length,
      itemBuilder: (context, index) {
        final asset = assets[index];
        return _AssetCard(
          asset: asset,
          isSelected: _selectedAssetIds.contains(asset.id),
          isSelectionMode: _isSelectionMode,
          onLongPress: () {

            setState(() {
              _isSelectionMode = true;
              _selectedAssetIds.add(asset.id);
            });
          },
          onSelect: (val) {
             setState(() {
                if (val == true) {
                  _selectedAssetIds.add(asset.id);
                } else {
                  _selectedAssetIds.remove(asset.id);
                  if (_selectedAssetIds.isEmpty) {
                    _isSelectionMode = false;
                  }
                }
             });
          },
          onEdit: () {
             Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AssetFormScreen(existingAsset: asset),
              ),
            );
          },
          onDelete: () {
            _showDeleteConfirmation(context, asset);
          },
          onUpdateStatus: () {
            showDialog(
              context: context,
              builder: (_) => AssetActionDialog(asset: asset),
            );
          },
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AssetDetailsScreen(asset: asset),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTableView(List<Asset> assets) {
    if (assets.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final double minWidth = 900;
        final double contentWidth = constraints.maxWidth < minWidth ? minWidth : constraints.maxWidth;

        return Scrollbar(
          thumbVisibility: true,
          trackVisibility: true,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: contentWidth,
              child: Column(
                children: [
                  // Header Row
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
                    ),
                    child: Row(
                      children: [
                        PermissionGate(
                          permissions: const [AppPermissions.assetUpdate, AppPermissions.assetDelete, AppPermissions.assetChangeStatus],
                          child: SizedBox(
                            width: 50,
                            child: Checkbox(
                              value: _isSelectionMode && _selectedAssetIds.containsAll(assets.map((e) => e.id)),
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _isSelectionMode = true;
                                    _selectedAssetIds.addAll(assets.map((e) => e.id));
                                  } else {
                                    _selectedAssetIds.clear();
                                    _isSelectionMode = false;
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                        const Expanded(flex: 2, child: Text('Asset', style: TextStyle(fontWeight: FontWeight.bold))),
                        const Expanded(flex: 2, child: Text('S/N', style: TextStyle(fontWeight: FontWeight.bold))),
                        const Expanded(flex: 1, child: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                        PermissionGate(
                          permissions: const [AppPermissions.assetUpdate, AppPermissions.assetDelete, AppPermissions.assetChangeStatus],
                          child: const Expanded(flex: 2, child: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
                        ),
                      ],
                    ),
                  ),
                  // Virtualized List
                  Expanded(
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: assets.length,
                      separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFEEEEEE)),
                      itemBuilder: (context, index) {
                        final asset = assets[index];
                        final isSelected = _selectedAssetIds.contains(asset.id);
                        
                        return InkWell(
                          onTap: _isSelectionMode ? () {
                             setState(() {
                               if (isSelected) {
                                 _selectedAssetIds.remove(asset.id);
                                 if (_selectedAssetIds.isEmpty) _isSelectionMode = false;
                               } else {
                                 _selectedAssetIds.add(asset.id);
                               }
                             });
                          } : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AssetHistoryListScreen(asset: asset),
                              ),
                            );
                          },
                          child: Container(
                            color: isSelected ? const Color(0xFFE53935).withValues(alpha: 0.05) : null,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                PermissionGate(
                                  permissions: const [AppPermissions.assetUpdate, AppPermissions.assetDelete, AppPermissions.assetChangeStatus],
                                  child: SizedBox(
                                    width: 50,
                                    child: Checkbox(
                                      value: isSelected,
                                      onChanged: (val) {
                                        setState(() {
                                          if (val == true) {
                                            _isSelectionMode = true;
                                            _selectedAssetIds.add(asset.id);
                                          } else {
                                            _selectedAssetIds.remove(asset.id);
                                            if (_selectedAssetIds.isEmpty) _isSelectionMode = false;
                                          }
                                        });
                                      },
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(asset.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                                      if (asset.serialNumber.isNotEmpty)
                                        Text(asset.serialNumber, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(asset.uiaNumber, style: const TextStyle(fontFamily: 'Monospace', fontSize: 13)),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: _StatusBadge(status: asset.status, isSmall: true),
                                  ),
                                ),
                                PermissionGate(
                                  permissions: const [AppPermissions.assetUpdate, AppPermissions.assetDelete, AppPermissions.assetChangeStatus],
                                  child: Expanded(
                                    flex: 2,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        PermissionGate(
                                          permissions: const [AppPermissions.assetUpdate],
                                          child: IconButton(
                                            icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => AssetFormScreen(existingAsset: asset),
                                                ),
                                              );
                                            },
                                            tooltip: 'Edit',
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        PermissionGate(
                                          permissions: const [AppPermissions.assetDelete],
                                          child: IconButton(
                                            icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () => _showDeleteConfirmation(context, asset),
                                            tooltip: 'Delete',
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        PermissionGate(
                                          permissions: const [AppPermissions.assetChangeStatus],
                                          child: IconButton(
                                            icon: const Icon(Icons.history, size: 20, color: Colors.orange),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () {
                                              showDialog(
                                                context: context,
                                                builder: (_) => AssetActionDialog(asset: asset),
                                              );
                                            },
                                            tooltip: 'Update Status',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context, Asset asset) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Asset'),
        content: Text('Are you sure you want to delete "${asset.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              setState(() => _isProcessing = true);
              final messenger = ScaffoldMessenger.of(context);
              
              try {
                await ref.read(assetControllerProvider.notifier).deleteAsset(asset.id);
                if (mounted) {
                   messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Asset deleted successfully.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              } finally {
                if (mounted) {
                  setState(() => _isProcessing = false);
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showBulkDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Assets'),
        content: Text('Are you sure you want to delete ${_selectedAssetIds.length} assets?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog first
              setState(() => _isProcessing = true);
              final messenger = ScaffoldMessenger.of(context);

              try {
                await ref.read(assetControllerProvider.notifier).deleteAssets(_selectedAssetIds.toList());
                
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('${_selectedAssetIds.length} assets deleted successfully.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  // Clear selection
                  setState(() {
                    _selectedAssetIds.clear();
                    _isSelectionMode = false;
                  });
                }
              } catch (e) {
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              } finally {
                if (mounted) {
                  setState(() => _isProcessing = false);
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }
  }



class _ViewToggleButton extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ViewToggleButton({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          size: 20,
          color: isSelected ? const Color(0xFFE53935) : Colors.grey,
        ),
      ),
    );
  }
}

class _AssetCard extends StatelessWidget {
  final Asset asset;
  final VoidCallback onTap;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onLongPress;
  final ValueChanged<bool?>? onSelect;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onUpdateStatus;

  const _AssetCard({
    required this.asset,
    required this.onTap,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onLongPress,
    this.onSelect,
    this.onEdit,
    this.onDelete,
    this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isSelectionMode ? () => onSelect?.call(!isSelected) : onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (isSelectionMode)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Checkbox(
                      value: isSelected,
                      onChanged: onSelect,
                      activeColor: const Color(0xFFE53935),
                    ),
                  ),
                // Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 60,
                    height: 60,
                    color: Colors.grey[100],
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
                        : const Icon(Icons.image, color: Colors.grey),
                  ),
                ),
                const SizedBox(width: 16),
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        asset.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        asset.uiaNumber,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(asset.createdAt),
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _StatusBadge(status: asset.status),
                    if (!isSelectionMode) ...[
                      const SizedBox(height: 8),
                      PermissionGate(
                        permissions: const [AppPermissions.assetUpdate, AppPermissions.assetDelete, AppPermissions.assetChangeStatus],
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PermissionGate(
                              permissions: const [AppPermissions.assetUpdate],
                              child: InkWell(
                                onTap: onEdit,
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.edit, size: 18, color: Colors.blue),
                                ),
                              ),
                            ),
                            PermissionGate(
                              permissions: const [AppPermissions.assetDelete],
                              child: InkWell(
                                onTap: onDelete,
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.delete, size: 18, color: Colors.red),
                                ),
                              ),
                            ),
                            PermissionGate(
                              permissions: const [AppPermissions.assetChangeStatus],
                              child: InkWell(
                                onTap: onUpdateStatus,
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.published_with_changes, size: 18, color: Colors.orange),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],

                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final aDate = DateTime(date.year, date.month, date.day);

    if (aDate == today) {
      return 'Today, ${DateFormat('h:mm a').format(date)}';
    } else {
      return DateFormat('MMM d, h:mm a').format(date);
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final AssetStatus status;
  final bool isSmall;

  const _StatusBadge({required this.status, this.isSmall = false});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case AssetStatus.available:
        color = Colors.green;
        break;
      case AssetStatus.assigned:
        color = Colors.blue;
        break;
      case AssetStatus.maintenance:
        color = Colors.red;
        break;
      case AssetStatus.lost:
        color = Colors.deepOrange;
        break;
      case AssetStatus.writtenOff:
        color = Colors.grey;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? 6 : 8, vertical: isSmall ? 2 : 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        status.toString().split('.').last.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: isSmall ? 10 : 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
