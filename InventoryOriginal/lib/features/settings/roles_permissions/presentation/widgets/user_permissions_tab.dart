import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/role_providers.dart';
import '../../domain/entities/user_override.dart';

class UserPermissionsTab extends ConsumerWidget {
  final String userId;

  const UserPermissionsTab({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissionsAsync = ref.watch(userPermissionsProvider(userId));

    return permissionsAsync.when(
      data: (data) => _PermissionsView(data: data),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, __) => Center(child: Text('Error: $e')),
    );
  }
}

class _PermissionsView extends StatelessWidget {
  final UserPermissions data;

  const _PermissionsView({required this.data});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSummaryCards(),
        const SizedBox(height: 24),
        _buildSectionHeader('Direct Overrides', Icons.bolt, Colors.orange),
        if (data.directPermissions.isEmpty)
          _buildEmptyCard('No direct overrides configured.')
        else
          ...data.directPermissions.map((o) => _OverrideCard(directOverride: o)),
        const SizedBox(height: 24),
        _buildSectionHeader('Inherited Permissions', Icons.account_tree_outlined, Colors.blue),
        _InheritedPermissionsList(permissions: data.rolePermissions),
      ],
    );
  }

  Widget _buildSummaryCards() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 2.5,
      children: [
        _SummaryCard(
          label: 'Effective',
          value: '${data.effectivePermissions.length}',
          icon: Icons.verified_user_outlined,
          color: Colors.green,
        ),
        _SummaryCard(
          label: 'Direct',
          value: '${data.directPermissions.length}',
          icon: Icons.bolt,
          color: Colors.orange,
        ),
        _SummaryCard(
          label: 'Allow',
          value: '${data.directPermissions.where((o) => o.isAllow).length}',
          icon: Icons.check_circle_outline,
          color: Colors.teal,
        ),
        _SummaryCard(
          label: 'Deny',
          value: '${data.directPermissions.where((o) => o.isDeny).length}',
          icon: Icons.block_flipped,
          color: Colors.red,
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Center(
        child: Text(
          message,
          style: TextStyle(color: Colors.grey[400], fontStyle: FontStyle.italic),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(
                label,
                style: TextStyle(color: Colors.grey[500], fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverrideCard extends StatelessWidget {
  final UserDirectOverride directOverride;

  const _OverrideCard({required this.directOverride});

  @override
  Widget build(BuildContext context) {
    final bool isExpired = directOverride.isExpired;
    final bool isScheduled = directOverride.isScheduled;

    return Opacity(
      opacity: isExpired ? 0.6 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: directOverride.isDeny ? Colors.red[100]! : Colors.grey[200]!,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    directOverride.code,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                _buildEffectBadge(),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              directOverride.description,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(
                  isExpired ? Icons.history : (isScheduled ? Icons.schedule : Icons.timer_outlined),
                  size: 14,
                  color: isExpired ? Colors.grey : Colors.blue,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _formatInterval(),
                    style: TextStyle(
                      fontSize: 11,
                      color: isExpired ? Colors.grey : Colors.grey[700],
                      fontWeight: isScheduled ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
                if (directOverride.status != 'permanent')
                  _StatusPill(status: directOverride.status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEffectBadge() {
    final isDeny = directOverride.isDeny;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (isDeny ? Colors.red : Colors.green).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isDeny) const Icon(Icons.warning_amber_rounded, size: 12, color: Colors.red),
          if (isDeny) const SizedBox(width: 4),
          Text(
            isDeny ? 'DENY' : 'ALLOW',
            style: TextStyle(
              color: isDeny ? Colors.red : Colors.green,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatInterval() {
    if (directOverride.validFrom == null && directOverride.validUntil == null) {
      return 'Permanent Access';
    }
    final from = directOverride.validFrom != null ? directOverride.validFrom!.split('T')[0] : 'Always';
    final until = directOverride.validUntil != null ? directOverride.validUntil!.split('T')[0] : 'Forever';
    return '$from ➔ $until';
  }
}

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case 'active': color = Colors.green; break;
      case 'scheduled': color = Colors.blue; break;
      case 'expired': color = Colors.grey; break;
      default: color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _InheritedPermissionsList extends StatelessWidget {
  final List<UserRolePermission> permissions;

  const _InheritedPermissionsList({required this.permissions});

  @override
  Widget build(BuildContext context) {
    final grouped = _groupPermissions(permissions);

    return Column(
      children: grouped.entries.map((e) {
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          child: ExpansionTile(
            title: Text(e.key, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: const Border(),
            children: e.value.map((p) => ListTile(
              dense: true,
              title: Text(p.code, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              subtitle: Text(p.description, style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.check, size: 16, color: Colors.green),
            )).toList(),
          ),
        );
      }).toList(),
    );
  }

  Map<String, List<UserRolePermission>> _groupPermissions(List<UserRolePermission> list) {
    final Map<String, List<UserRolePermission>> groups = {
      'Assets': [],
      'Users': [],
      'Reports': [],
      'Imports': [],
      'Settings': [],
      'Security': [],
      'Others': [],
    };

    for (var p in list) {
      if (p.code.startsWith('asset.')) {
        groups['Assets']!.add(p);
      } else if (p.code.startsWith('user.')) {
        groups['Users']!.add(p);
      } else if (p.code.startsWith('report.')) {
        groups['Reports']!.add(p);
      } else if (p.code.startsWith('import.')) {
        groups['Imports']!.add(p);
      } else if (p.code.startsWith('role.') || p.code.startsWith('permission.')) {
        groups['Security']!.add(p);
      } else if (p.code.contains('view') || p.code.contains('update')) {
        groups['Settings']!.add(p);
      } else {
        groups['Others']!.add(p);
      }
    }

    groups.removeWhere((k, v) => v.isEmpty);
    return groups;
  }
}
