import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/import_state.dart';
import '../providers/import_controller.dart';

class EditableAssetTable extends ConsumerWidget {
  final List<ImportItem<ParsingAsset>> assets;
  final List<ImportItem<ParsingCategory>> categories;
  final List<ImportItem<ParsingUser>> users;

  const EditableAssetTable({
    super.key,
    required this.assets,
    required this.categories,
    required this.users,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Filter out deleted items from view
    final visibleAssets = assets.where((a) => a.status != ImportStatus.softDeleted && a.status != ImportStatus.deleted).toList();
    
    return ListView.builder(
      itemCount: visibleAssets.length,
      itemBuilder: (context, index) {
        final item = visibleAssets[index];
        bool hasError = item.errorMessages.isNotEmpty;
        bool hasWarning = item.warningMessages.isNotEmpty;
        
        return Card(
           margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
           shape: RoundedRectangleBorder(
             side: BorderSide(
               color: hasError ? Colors.red : (hasWarning ? Colors.orange : Colors.transparent),
               width: hasError || hasWarning ? 2 : 0
             ),
             borderRadius: BorderRadius.circular(8)
           ),
           child: Padding(
             padding: const EdgeInsets.all(8.0),
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                  // Header: Name + Actions
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: item.data.name,
                          decoration: const InputDecoration(labelText: 'Asset Name', isDense: true),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          onFieldSubmitted: (val) {
                             ref.read(importControllerProvider.notifier).updateAsset(item.id, item.data.copyWith(name: val));
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () {
                           ref.read(importControllerProvider.notifier).deleteAsset(item.id);
                           
                           final messenger = ScaffoldMessenger.of(context);
                           messenger.hideCurrentSnackBar();
                           messenger.showSnackBar(SnackBar(
                             content: const Text("Asset deleted."),
                             duration: const Duration(seconds: 4),
                             behavior: SnackBarBehavior.floating,
                             action: SnackBarAction(
                               label: "UNDO", 
                               onPressed: () {
                                 ref.read(importControllerProvider.notifier).undoDeleteAsset(item.id);
                               }
                             ),
                           ));
                        },
                      )
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Row 2: UIA, Serial, Section
                  Row(
                    children: [
                       Expanded(
                         child: TextFormField(
                            initialValue: item.data.uiaNumber,
                            decoration: const InputDecoration(labelText: 'UIA Number', isDense: true),
                            onFieldSubmitted: (val) {
                               ref.read(importControllerProvider.notifier).updateAsset(item.id, item.data.copyWith(uiaNumber: val));
                            },
                         ),
                       ),
                       const SizedBox(width: 8),
                       Expanded(
                         child: TextFormField(
                            initialValue: item.data.serialNumber,
                            decoration: const InputDecoration(labelText: 'Serial No.', isDense: true),
                            onFieldSubmitted: (val) {
                               ref.read(importControllerProvider.notifier).updateAsset(item.id, item.data.copyWith(serialNumber: val));
                            },
                         ),
                       ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text("Category: ${item.data.categoryName}", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 4),
                  if (item.errorMessages.isNotEmpty)
                    Text(item.errorMessages.join(", "), style: const TextStyle(color: Colors.red, fontSize: 12)),
                  if (item.warningMessages.isNotEmpty)
                     Text(item.warningMessages.join(", "), style: const TextStyle(color: Colors.orange, fontSize: 12)),
               ],
             ),
           ),
        );
      },
    );
  }
}
