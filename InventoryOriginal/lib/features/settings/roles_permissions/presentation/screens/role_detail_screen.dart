import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/role_providers.dart';
import '../controllers/role_controller.dart';
import '../../domain/entities/role_permission.dart' as entity;

class RoleDetailScreen extends ConsumerStatefulWidget {
  final String roleId;
  final String roleName;

  const RoleDetailScreen({
    super.key,
    required this.roleId,
    required this.roleName,
  });

  @override
  ConsumerState<RoleDetailScreen> createState() => _RoleDetailScreenState();
}

class _RoleDetailScreenState extends ConsumerState<RoleDetailScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final Set<String> _localPermissions = {};
  bool _isInitialized = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onToggle(String code, bool value) {
    setState(() {
      if (value) {
        _localPermissions.add(code);
      } else {
        _localPermissions.remove(code);
      }
    });
  }

  Future<void> _saveChanges() async {
    await ref.read(roleControllerProvider.notifier).updateRolePermissions(
      widget.roleId,
      _localPermissions.toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleDetailAsync = ref.watch(roleDetailProvider(widget.roleId));
    final allPermissionsAsync = ref.watch(permissionListProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(widget.roleName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _saveChanges,
            icon: const Icon(Icons.check, color: Colors.green),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search permissions...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
            ),
          ),
          Expanded(
            child: roleDetailAsync.when(
              data: (entity.RoleDetail role) {
                if (!_isInitialized) {
                  _localPermissions.addAll(role.permissions);
                  _isInitialized = true;
                }

                return allPermissionsAsync.when(
                  data: (List<entity.Permission> allPermissions) {
                    final bundles = _groupPermissions(allPermissions);
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: bundles.entries.map((entry) {
                        return _PermissionBundle(
                          title: entry.key,
                          permissions: entry.value,
                          selectedPermissions: _localPermissions,
                          searchQuery: _searchQuery,
                          onToggle: _onToggle,
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, __) => Center(child: Text('Error: $e')),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, __) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, List<entity.Permission>> _groupPermissions(List<entity.Permission> permissions) {
    final Map<String, List<entity.Permission>> groups = {
      'Assets': [],
      'Users': [],
      'Reports': [],
      'Imports': [],
      'Settings': [],
      'Security': [],
      'Others': [],
    };

    for (var p in permissions) {
      if (p.code.startsWith('asset.')) {
        groups['Assets']!.add(p);
      } else if (p.code.startsWith('user.')) {
        groups['Users']!.add(p);
      } else if (p.code.startsWith('report.')) {
        groups['Reports']!.add(p);
      } else if (p.code.startsWith('import.')) {
        groups['Imports']!.add(p);
      } else if (p.code.contains('.view') || p.code.contains('.update') || p.code.startsWith('category.') || p.code.startsWith('location.')) {
         // Some overlap here, logic needs to be careful
         if (p.code.startsWith('category.') || p.code.startsWith('location.') || p.code.startsWith('unit.') || p.code.startsWith('building.') || p.code.startsWith('level.') || p.code.startsWith('department.')) {
            groups['Settings']!.add(p);
         } else if (p.code.startsWith('role.') || p.code.startsWith('permission.')) {
            groups['Security']!.add(p);
         } else {
            groups['Others']!.add(p);
         }
      } else if (p.code.startsWith('role.') || p.code.startsWith('permission.')) {
        groups['Security']!.add(p);
      } else {
        groups['Others']!.add(p);
      }
    }

    // Clean empty groups
    groups.removeWhere((key, value) => value.isEmpty);
    return groups;
  }
}

class _PermissionBundle extends StatelessWidget {
  final String title;
  final List<entity.Permission> permissions;
  final Set<String> selectedPermissions;
  final String searchQuery;
  final Function(String, bool) onToggle;

  const _PermissionBundle({
    required this.title,
    required this.permissions,
    required this.selectedPermissions,
    required this.searchQuery,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final filteredPermissions = permissions.where((p) =>
      p.code.contains(searchQuery) || p.description.toLowerCase().contains(searchQuery)
    ).toList();

    if (filteredPermissions.isEmpty && searchQuery.isNotEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      color: Colors.white,
      child: ExpansionTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        leading: Icon(_getBundleIcon(title), color: const Color(0xFFE53935)),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: const Border(),
        children: filteredPermissions.map((p) {
          final isSelected = selectedPermissions.contains(p.code);
          final isDangerous = p.code.contains('delete') || p.code.contains('grant') || p.code.contains('admin');

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: isSelected ? Colors.green.withValues(alpha: 0.02) : null,
              borderRadius: BorderRadius.circular(8),
              border: isDangerous && isSelected ? Border.all(color: Colors.red.withValues(alpha: 0.3)) : null,
            ),
            child: SwitchListTile(
              title: Text(
                p.code,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                  color: isDangerous && isSelected ? Colors.red[700] : null,
                ),
              ),
              subtitle: Text(p.description, style: const TextStyle(fontSize: 12)),
              value: isSelected,
              activeColor: isDangerous ? Colors.red : Colors.green,
              onChanged: (val) => onToggle(p.code, val),
              secondary: isDangerous && isSelected ? const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20) : null,
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _getBundleIcon(String title) {
    switch (title) {
      case 'Assets': return Icons.inventory_2_outlined;
      case 'Users': return Icons.people_outline;
      case 'Reports': return Icons.bar_chart_rounded;
      case 'Imports': return Icons.file_upload_outlined;
      case 'Settings': return Icons.settings_outlined;
      case 'Security': return Icons.security_outlined;
      default: return Icons.extension_outlined;
    }
  }
}
