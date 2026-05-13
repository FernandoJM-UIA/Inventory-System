import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';
import 'package:inventory_ibero/features/assets/presentation/providers/asset_providers.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_form_screen.dart';
import 'package:inventory_ibero/features/assets/presentation/widgets/asset_timeline_tile.dart';
import 'package:inventory_ibero/features/assets/presentation/widgets/asset_action_dialog.dart';
import 'package:inventory_ibero/features/assets/presentation/controllers/asset_details_controller.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/core/utils/date_formatter.dart';
import '../../../../core/auth/app_permissions.dart';
import '../../../../core/presentation/widgets/permission_gate.dart';
import '../../../../core/presentation/widgets/app_image_widget.dart';


class AssetDetailsScreen extends ConsumerStatefulWidget {
  final Asset asset;

  const AssetDetailsScreen({super.key, required this.asset});

  @override
  ConsumerState<AssetDetailsScreen> createState() => _AssetDetailsScreenState();
}

class _AssetDetailsScreenState extends ConsumerState<AssetDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(assetDetailsControllerProvider.notifier).loadAssetDetails(widget.asset.id);
    });
  }

  void _openActionDialog(Asset asset) {
    showDialog(
      context: context,
      builder: (_) => AssetActionDialog(asset: asset),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailsState = ref.watch(assetDetailsControllerProvider);
    
    // Fallback to widget.asset if not loaded yet to avoid flickering
    final asset = detailsState is AssetDetailsLoaded ? detailsState.asset : widget.asset;
    final history = detailsState is AssetDetailsLoaded ? detailsState.history : <AssetHistoryLog>[];
    final isLoading = detailsState is AssetDetailsLoading;
    final error = detailsState is AssetDetailsError ? detailsState.message : null;

    final latestNote = history.where((log) => log.notes.isNotEmpty).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(asset.name),
        actions: [
          PermissionGate(
            permissions: const [AppPermissions.assetUpdate],
            child: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                 Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AssetFormScreen(existingAsset: asset),
                  ),
                );
              },
            ),
          ),
        ],

      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: AppImageWidget(
                imageUrl: asset.imageUrl,
                type: AppImageType.asset,
                size: 200,
                width: double.infinity,
                height: 200,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(height: 24),
            _DetailSection(
            title: "Identification",
            children: [
              _DetailRow(label: "Serial Number", value: asset.serialNumber),
              _DetailRow(label: "UIA Number", value: asset.uiaNumber),
              _DetailRow(label: "Asset ID", value: asset.id),
            ],
          ),
          const SizedBox(height: 24),
          _DetailSection(
            title: "Categorization",
            children: [
              _DetailRow(label: "Category", value: asset.categoryName ?? asset.categoryId),
              _DetailRow(label: "Location", value: asset.locationName ?? asset.locationId ?? "Not Specified"),
              _DetailRow(label: "Unit", value: asset.unitOfMeasure),
            ],
          ),
          const SizedBox(height: 24),
          _DetailSection(
            title: "Status & Assignment",
            children: [
              _DetailRow(
                label: "Status",
                value: asset.status.name.toUpperCase(),
                valueColor: _getStatusColor(asset.status),
              ),
              _DetailRow(
                  label: "Assigned To",
                  value: asset.assignedUserId ?? "Unassigned"),
              if (asset.assignedDate != null)
                _DetailRow(
                    label: "Assigned Date",
                    value: asset.assignedDate.toString().split(' ')[0]),
              
              const SizedBox(height: 16),
              PermissionGate(
                permissions: const [AppPermissions.assetChangeStatus],
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _openActionDialog(asset),
                    icon: const Icon(Icons.settings_suggest),
                    label: const Text("Manage Status"),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                    ),
                  ),
                ),
              ),

            ],
          ),
          const SizedBox(height: 24),
          if (asset.customNotes?.isNotEmpty ?? false) ...[
            _DetailSection(
              title: "Current Notes",
              children: [
                Text(asset.customNotes!,
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
            const SizedBox(height: 24),
          ],
          if (latestNote != null) ...[
            _DetailSection(
              title: "Latest Activity",
              children: [
                if (latestNote.headerTitle != null)
                  Text(latestNote.headerTitle!, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (latestNote.description != null)
                  Text(latestNote.description!),
                const SizedBox(height: 8),
                Text(latestNote.notes, style: const TextStyle(fontStyle: FontStyle.italic)),
                const SizedBox(height: 8),
                Text(
                  DateFormatter.formatFullDateTime(latestNote.timestamp),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
          Text(
            "Activity History",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          if (isLoading)
            const Center(child: CircularProgressIndicator())
          else if (error != null)
            Center(child: Text(error, style: const TextStyle(color: Colors.red)))
          else if (history.isNotEmpty)
            ...history.map((log) => AssetTimelineTile(
                  log: log,
                  isFirst: history.first == log,
                  isLast: history.last == log,
                ))
          else
            const Text("No history available"),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(AssetStatus status) {
    switch (status) {
      case AssetStatus.available:
        return Colors.green;
      case AssetStatus.assigned:
        return Colors.orange;
      case AssetStatus.maintenance:
      case AssetStatus.lost:
      case AssetStatus.writtenOff:
        return Colors.red;
    }
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DetailSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Colors.grey[600],
                letterSpacing: 1.2,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
