import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/export_service.dart';
import '../../../../features/auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/master_data/presentation/controllers/master_data_controller.dart';
import 'package:inventory_ibero/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:inventory_ibero/features/master_data/domain/entities/master_data.dart';
import '../controllers/user_controller.dart';
import '../providers/user_providers.dart';
import '../../../../core/auth/authorization_service.dart';
import '../../../../core/auth/app_permissions.dart';
import '../../../../core/presentation/widgets/permission_gate.dart';

import 'user_form_screen.dart';

import 'user_details_screen.dart';

class UserListScreen extends ConsumerStatefulWidget {
  const UserListScreen({super.key});

  @override
  ConsumerState<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends ConsumerState<UserListScreen> {
  final _searchController = TextEditingController();
  String? _selectedDepartmentId;
  bool _isCardView = true;
  
  // Bulk Selection
  bool _isSelectionMode = false;
  final Set<String> _selectedUserIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(userControllerProvider.notifier).loadUsers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    ref.read(userControllerProvider.notifier).loadUsers(
          searchQuery: value,
          departmentId: _selectedDepartmentId,
        );
  }

  void _onDepartmentChanged(String? value) {
    setState(() {
      _selectedDepartmentId = value;
    });
    ref.read(userControllerProvider.notifier).loadUsers(
          searchQuery: _searchController.text,
          departmentId: value,
        );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Users'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer(
              builder: (context, ref, child) {
                final departmentsState = ref.watch(masterDataControllerProvider(MasterDataType.department));
                return InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedDepartmentId,
                      isDense: true,
                      items: [
                        const DropdownMenuItem(value: null, child: Text('All Departments')),
                        if (departmentsState is MasterDataLoaded)
                          ...departmentsState.items.map(
                            (dept) => DropdownMenuItem(value: dept.id, child: Text(dept.name)),
                          ),
                      ],
                      onChanged: (val) {
                        _onDepartmentChanged(val);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _onDepartmentChanged(null);
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: Colors.white,
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userState = ref.watch(userControllerProvider);
    final authService = ref.watch(authorizationServiceProvider);
    
    if (!authService.can(AppPermissions.userView)) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'Access Restricted',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('Guest users cannot manage users.'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: _isSelectionMode
            ? Text('${_selectedUserIds.length} Selected')
            : const Text('Users', style: TextStyle(fontWeight: FontWeight.bold)),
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
                    _selectedUserIds.clear();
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
                  if (userState is UserLoaded) {
                     setState(() {
                       final allIds = userState.users.map((e) => e.id).toSet();
                       final allSelected = allIds.every((id) => _selectedUserIds.contains(id));
                       
                       if (allSelected) {
                         _selectedUserIds.clear();
                         _isSelectionMode = false;
                       } else {
                         _selectedUserIds.addAll(allIds);
                       }
                     });
                  }
               },
             ),
             PermissionGate(
               permissions: const [AppPermissions.userDelete],
               child: IconButton(
                 icon: const Icon(Icons.delete, color: Color(0xFFE53935)),
                 onPressed: () {
                   _showBulkDeleteConfirmation(context);
                 },
               ),
             ),
           ],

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
                    hintText: 'Search users...',
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.filter_list),
                      onPressed: _showFilterDialog,
                      color: _selectedDepartmentId != null ? const Color(0xFFE53935) : Colors.grey,
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                  onChanged: _onSearchChanged,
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
                            title: const Text('Export Users'),
                            content: const Text('Choose export format:'),
                            actions: [
                              TextButton(
                                onPressed: () async {
                                  Navigator.pop(context);
                                  final users = (userState is UserLoaded) ? userState.users : <User>[];
                                  if (users.isNotEmpty) {
                                    await ExportService().exportUsersToCsv(users);
                                  }
                                },
                                child: const Text('CSV'),
                              ),
                              TextButton(
                                onPressed: () async {
                                  Navigator.pop(context);
                                  final users = (userState is UserLoaded) ? userState.users : <User>[];
                                  if (users.isNotEmpty) {
                                    await ExportService().exportUsersToPdf(users);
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
                  ],
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: Builder(
              builder: (context) {
                if (userState is UserLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (userState is UserError) {
                  return Center(child: Text('Error: ${userState.message}'));
                } else if (userState is UserLoaded) {
                  if (userState.users.isEmpty) {
                    return const Center(child: Text('No users found.'));
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      await ref.read(authorizationServiceProvider).refreshPermissions();
                      await ref.read(userControllerProvider.notifier).loadUsers();
                    },
                    child: _isCardView
                        ? _buildCardView(userState.users)
                        : _buildTableView(userState.users),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: PermissionGate(
        permissions: const [AppPermissions.userCreate],
        child: FloatingActionButton(
          heroTag: 'user_list_fab',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const UserFormScreen(),
              ),
            );
          },
          backgroundColor: const Color(0xFFE53935),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),

    );
  }

  Widget _buildCardView(List<User> users) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];
        return _UserCard(
          user: user,
          isSelected: _selectedUserIds.contains(user.id),
          isSelectionMode: _isSelectionMode,
          onLongPress: () {
            setState(() {
              _isSelectionMode = true;
              _selectedUserIds.add(user.id);
            });
          },
          onSelect: (val) {
             setState(() {
                if (val == true) {
                  _selectedUserIds.add(user.id);
                } else {
                  _selectedUserIds.remove(user.id);
                  if (_selectedUserIds.isEmpty) {
                    _isSelectionMode = false;
                  }
                }
             });
          },
          onEdit: () {
             Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserFormScreen(user: user),
              ),
            );
          },
          onDelete: () {
            _showDeleteConfirmation(context, user);
          },
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserDetailsScreen(user: user),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTableView(List<User> users) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          onSelectAll: (value) {
            setState(() {
              if (value == true) {
                _selectedUserIds.addAll(users.map((u) => u.id));
                _isSelectionMode = true;
              } else {
                _selectedUserIds.clear();
                _isSelectionMode = false;
              }
            });
          },
          columns: const [
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Role')),
            DataColumn(label: Text('Email')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],

          rows: users.map((user) {
            final isSelected = _selectedUserIds.contains(user.id);
            return DataRow(
              selected: isSelected,
              onSelectChanged: (selected) {
                setState(() {
                  if (selected == true) {
                    _selectedUserIds.add(user.id);
                    _isSelectionMode = true;
                  } else {
                    _selectedUserIds.remove(user.id);
                    if (_selectedUserIds.isEmpty) {
                      _isSelectionMode = false;
                    }
                  }
                });
              },
              cells: [
                DataCell(Text('${user.firstName} ${user.lastName}')),
                DataCell(Text(user.role.toString().split('.').last.toUpperCase())),
                DataCell(Text(user.email)),
                DataCell(_StatusBadge(isActive: user.isActive, isSmall: true)),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.visibility, size: 20, color: Colors.grey),
                        tooltip: 'View Details',
                        onPressed: () {
                           Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => UserDetailsScreen(user: user),
                            ),
                          );
                        },
                      ),
                      PermissionGate(
                        permissions: const [AppPermissions.userUpdate],
                        child: IconButton(
                          icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                          tooltip: 'Edit',
                          onPressed: () {
                             Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserFormScreen(user: user),
                              ),
                            );
                          },
                        ),
                      ),
                      PermissionGate(
                        permissions: const [AppPermissions.userDelete],
                        child: IconButton(
                          icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                          tooltip: 'Delete',
                          onPressed: () {
                             _showDeleteConfirmation(context, user);
                          },
                        ),
                      ),
                    ],

                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }


  void _showDeleteConfirmation(BuildContext context, User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Are you sure you want to delete "${user.firstName} ${user.lastName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(userControllerProvider.notifier).deleteUser(user.id);
              Navigator.pop(context);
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
        title: const Text('Delete Users'),
        content: Text('Are you sure you want to delete ${_selectedUserIds.length} users?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(userControllerProvider.notifier).deleteUsers(_selectedUserIds.toList());
              setState(() {
                _selectedUserIds.clear();
                _isSelectionMode = false;
              });
              Navigator.pop(context);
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


class _UserCard extends StatelessWidget {
  final User user;
  final VoidCallback onTap;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onLongPress;
  final ValueChanged<bool?>? onSelect;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _UserCard({
    required this.user,
    required this.onTap,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onLongPress,
    this.onSelect,
    this.onEdit,
    this.onDelete,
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
                // Avatar
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: user.photoUrl != null
                      ? (user.photoUrl!.startsWith('http')
                          ? NetworkImage(user.photoUrl!)
                          : FileImage(File(user.photoUrl!)) as ImageProvider)
                      : null,
                  child: user.photoUrl == null
                      ? const Icon(Icons.person, color: Colors.grey)
                      : null,
                ),
                const SizedBox(width: 16),
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${user.firstName} ${user.lastName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.role.toString().split('.').last.toUpperCase(),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _StatusBadge(isActive: user.isActive),
                    if (!isSelectionMode) ...[
                      const SizedBox(height: 8),
                      PermissionGate(
                        permissions: const [AppPermissions.userUpdate, AppPermissions.userDelete],
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PermissionGate(
                              permissions: const [AppPermissions.userUpdate],
                              child: InkWell(
                                onTap: onEdit,
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.edit, size: 18, color: Colors.blue),
                                ),
                              ),
                            ),
                            PermissionGate(
                              permissions: const [AppPermissions.userDelete],
                              child: InkWell(
                                onTap: onDelete,
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.delete, size: 18, color: Colors.red),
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
}

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  final bool isSmall;

  const _StatusBadge({required this.isActive, this.isSmall = false});

  @override
  Widget build(BuildContext context) {
    final color = isActive ? Colors.green : Colors.grey;
    final text = isActive ? 'ACTIVE' : 'INACTIVE';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? 6 : 8, vertical: isSmall ? 2 : 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: isSmall ? 10 : 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
