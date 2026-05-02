import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/asset.dart';
import '../controllers/asset_action_controller.dart';
import '../providers/asset_providers.dart';
import '../../../../core/presentation/widgets/searchable_selection_sheet.dart';
import '../../../../features/auth/domain/entities/user.dart';
import '../../../../features/user_management/presentation/providers/user_providers.dart';
import '../../../../features/user_management/presentation/controllers/user_controller.dart';

class AssetActionDialog extends ConsumerStatefulWidget {
  final Asset asset;

  const AssetActionDialog({super.key, required this.asset});

  @override
  ConsumerState<AssetActionDialog> createState() => _AssetActionDialogState();
}

class _AssetActionDialogState extends ConsumerState<AssetActionDialog> {
  late AssetStatus _selectedStatus;
  final _notesController = TextEditingController();
  final _assignedUserController = TextEditingController(); // Stores User ID
  String _assignedUserName = ''; // Stores User Name for display

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.asset.status;
    if (widget.asset.assignedUserId != null) {
      _assignedUserController.text = widget.asset.assignedUserId!;
      // NOTE: We don't have the user name readily available unless we fetch it. 
      // For now, we leave it empty or fetch if needed. 
      // But for *new* assignments, we will set it from selection.
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _assignedUserController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedStatus == AssetStatus.assigned && _assignedUserController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a user to assign.'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      final actionController = ref.read(assetActionControllerProvider.notifier);
      
      String statusString;
      switch (_selectedStatus) {
        case AssetStatus.available: statusString = 'available'; break;
        case AssetStatus.assigned: statusString = 'assigned'; break;
        case AssetStatus.maintenance: statusString = 'maintenance'; break;
        case AssetStatus.lost: statusString = 'lost'; break;
        case AssetStatus.writtenOff: statusString = 'writtenOff'; break;
      }

      if (_selectedStatus == AssetStatus.assigned) {
        await actionController.assignAsset(
          assetId: widget.asset.id,
          userId: _assignedUserController.text,
          notes: _notesController.text,
        );
      } else if (_selectedStatus == AssetStatus.available) {
        await actionController.returnAsset(
          assetId: widget.asset.id,
          notes: _notesController.text,
        );
      } else if (_selectedStatus == AssetStatus.maintenance) {
        await actionController.setMaintenance(
          assetId: widget.asset.id,
          notes: _notesController.text,
        );
      } else {
        await actionController.generalStatusUpdate(
          assetId: widget.asset.id,
          status: statusString,
          notes: _notesController.text,
        );
      }

      if (mounted) {
        final state = ref.read(assetActionControllerProvider);
        if (state is AssetActionSuccess) {
           Navigator.pop(context);
           ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.green,
            ),
          );
        } else if (state is AssetActionError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Update Status',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Status Dropdown
            InputDecorator(
              decoration: InputDecoration(
                labelText: 'New Status',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<AssetStatus>(
                  value: _selectedStatus,
                  isExpanded: true,
                  items: AssetStatus.values.map((s) {
                    return DropdownMenuItem(
                      value: s,
                      child: Text(
                        s.toString().split('.').last.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedStatus = val);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (_selectedStatus == AssetStatus.assigned) ...[
              Consumer(
                builder: (context, ref, child) {
                  final usersAsync = ref.watch(usersProvider);
                  
                  return InkWell(
                    onTap: () {
                      usersAsync.when(
                        data: (users) {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => SearchableSelectionSheet<User>(
                              title: 'Assign User',
                              items: users,
                              itemLabelBuilder: (user) => '${user.firstName} ${user.lastName}',
                              searchPredicate: (user, query) => 
                                  user.firstName.toLowerCase().contains(query.toLowerCase()) || 
                                  user.lastName.toLowerCase().contains(query.toLowerCase()) ||
                                  user.email.toLowerCase().contains(query.toLowerCase()),
                              onSelected: (user) {
                                setState(() {
                                  _assignedUserController.text = user.id;
                                  _assignedUserName = '${user.firstName} ${user.lastName}';
                                });
                              },
                              itemBuilder: (user) => ListTile(
                                  leading: CircleAvatar(
                                    backgroundImage: user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
                                    child: user.photoUrl == null ? Text(user.firstName[0]) : null,
                                  ),
                                  title: Text('${user.firstName} ${user.lastName}'),
                                  subtitle: Text(user.email),
                                  trailing: _assignedUserController.text == user.id ? const Icon(Icons.check, color: Colors.green) : null,
                              ),
                            ),
                          );
                        },
                        loading: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Loading users...'), duration: Duration(seconds: 1)),
                          );
                        },
                        error: (err, stack) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to load users: $err'), backgroundColor: Colors.red),
                          );
                        },
                      );
                    },
                    child: IgnorePointer(
                      child: TextField(
                        controller: TextEditingController(text: _assignedUserName.isNotEmpty ? _assignedUserName : (_assignedUserController.text.isNotEmpty ? "User ID: ${_assignedUserController.text}" : "")),
                        decoration: InputDecoration(
                          labelText: 'Assigned User',
                          hintText: "Tap to search user...",
                          suffixIcon: usersAsync.isLoading 
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                              : const Icon(Icons.arrow_drop_down),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],

            // Notes
            TextField(
              controller: _notesController,
              decoration: InputDecoration(
                labelText: 'Notes / Reason',
                hintText: 'Enter details about this change...',
                alignLabelWithHint: true,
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
            const SizedBox(height: 32),

            // Actions
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      foregroundColor: Colors.grey[600],
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton(
                    onPressed: ref.watch(assetActionControllerProvider) is AssetActionLoading ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: ref.watch(assetActionControllerProvider) is AssetActionLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text(
                            'Update',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
