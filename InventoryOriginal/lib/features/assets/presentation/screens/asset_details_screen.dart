import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';
import 'package:inventory_ibero/features/assets/presentation/providers/asset_providers.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_form_screen.dart';
import 'package:inventory_ibero/features/assets/presentation/widgets/asset_timeline_tile.dart';
import 'package:inventory_ibero/features/assets/presentation/controllers/asset_details_controller.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';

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

  Future<void> _returnAsset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Return Asset"),
        content: const Text("Are you sure you want to return this asset to stock?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Return"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Implement return logic
      try {
        await ref.read(assetControllerProvider.notifier).returnAsset(widget.asset.id, "Returned via detail screen");
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Asset returned successfully")),
          );
          // Refresh details
          ref.read(assetDetailsControllerProvider.notifier).loadAssetDetails(widget.asset.id);
        }
      } catch (e) {
         if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error: $e")),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailsState = ref.watch(assetDetailsControllerProvider);
    
    // Fallback to widget.asset if not loaded yet to avoid flickering
    final asset = detailsState is AssetDetailsLoaded ? detailsState.asset : widget.asset;
    final history = detailsState is AssetDetailsLoaded ? detailsState.history : <AssetHistoryLog>[];
    final isLoading = detailsState is AssetDetailsLoading;
    final error = detailsState is AssetDetailsError ? detailsState.message : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(asset.name),
        actions: [
          IconButton(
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
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
              _DetailRow(label: "Section", value: asset.sectionId),
              _DetailRow(label: "Location", value: asset.locationId),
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
              
              if (asset.status == AssetStatus.assigned) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _returnAsset,
                    icon: const Icon(Icons.assignment_return),
                    label: const Text("Return to Stock"),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.orange,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          if (asset.customNotes?.isNotEmpty ?? false)
            _DetailSection(
              title: "Notes",
              children: [
                Text(asset.customNotes!,
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          const SizedBox(height: 32),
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
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
