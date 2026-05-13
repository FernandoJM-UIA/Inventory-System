import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/import_state.dart';
import '../providers/import_controller.dart';
import '../widgets/editable_asset_table.dart';
import '../widgets/editable_user_table.dart';
import '../widgets/import_summary_card.dart';
import '../../../../../../core/presentation/widgets/processing_overlay.dart';

class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({super.key});

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _isCommitting = false;

  @override
  Widget build(BuildContext context) {
    final importStateAsync = ref.watch(importControllerProvider);

    return ProcessingOverlay(
      isVisible: _isCommitting,
      title: 'Committing Changes',
      messages: const [
        'Writing in database...',
        'Creating new assets...',
        'Assigning users...',
        'Finalizing import...',
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Preview Import'),
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Summary'),
              Tab(text: 'Assets'),
              Tab(text: 'Users & Categories'),
            ],
          ),
          actions: [
             Padding(
               padding: const EdgeInsets.only(right: 16),
               child: TextButton.icon(
                 onPressed: _isCommitting ? null : () async {
                    setState(() => _isCommitting = true);
                    
                    // Small delay to let UI update and show overlay
                    await Future.delayed(const Duration(milliseconds: 300));
                    
                    String? error;
                    try {
                      error = await ref.read(importControllerProvider.notifier).commit();
                    } catch (e) {
                      error = e.toString();
                    }
                    
                    if (!context.mounted) return;
                    
                    setState(() => _isCommitting = false);

                    if (error == null) {
                      // Success Dialog before popping
                      await showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => AlertDialog(
                          title: const Row(children: [
                            Icon(Icons.check_circle, color: Colors.green),
                            SizedBox(width: 8),
                            Text('Import Successful')
                          ]),
                          content: const Text('All assets and users have been successfully imported.'),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context); // Close dialog
                                Navigator.popUntil(context, (route) => route.isFirst); // Go to home
                              },
                              child: const Text('OK'),
                            )
                          ],
                        ),
                      );
                    } else {
                      final messenger = ScaffoldMessenger.of(context);
                      messenger.hideCurrentSnackBar();
                      messenger.showSnackBar(SnackBar(
                        content: Row(children: [const Icon(Icons.error, color: Colors.white), const SizedBox(width: 8), Expanded(child: Text("Commit Failed: $error"))]),
                        backgroundColor: Colors.red[700],
                        duration: const Duration(seconds: 5),
                        behavior: SnackBarBehavior.floating,
                      ));
                    }
                 },
                 icon: const Icon(Icons.check, color: Colors.green),
                 label: const Text('Commit Import', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
               ),
             )
          ],
        ),
        body: importStateAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text("Error: $err")),
          data: (state) {
            if (state.assets.isEmpty && state.users.isEmpty) {
               return const Center(child: Text("No data found to import. Check file format."));
            }
            
            return TabBarView(
              controller: _tabController,
              children: [
                 _buildSummaryTab(state),
                 EditableAssetTable(assets: state.assets, categories: state.categories, users: state.users),
                 EditableUserTable(users: state.users, categories: state.categories),
              ],
            );
          },
        ),
      ),
    );
  }
  Widget _buildSummaryTab(ImportSessionState state) {
    // Stats
    int newAssets = state.assets.where((a) => a.isNew && a.status != ImportStatus.deleted && a.status != ImportStatus.duplicate).length;
    int duplicates = state.assets.where((a) => a.status == ImportStatus.duplicate).length;
    int newUsers = state.users.where((u) => u.isNew).length;
    int newCategories = state.categories.where((s) => s.isNew).length;
    int errors = state.assets.where((a) => a.errorMessages.isNotEmpty).length + 
                 state.users.where((u) => u.errorMessages.isNotEmpty).length;
    int warnings = state.assets.where((a) => a.warningMessages.isNotEmpty).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
           ImportSummaryCard(
             title: 'Assets to Create',
             count: newAssets,
             icon: Icons.inventory,
             color: Colors.blue,
           ),
           const SizedBox(height: 10),
           ImportSummaryCard(
             title: 'New Users',
             count: newUsers,
             icon: Icons.person_add,
             color: Colors.orange,
           ),
           const SizedBox(height: 10),
           ImportSummaryCard(
             title: 'New Categories',
             count: newCategories,
             icon: Icons.view_column,
             color: Colors.purple,
           ),
           if (duplicates > 0) ...[
             const SizedBox(height: 10),
             Card(
               color: Colors.orange[50], // Soft Orange for warning
               elevation: 0,
               shape: RoundedRectangleBorder(
                 side: BorderSide(color: Colors.orange[200]!, width: 1),
                 borderRadius: BorderRadius.circular(12),
               ),
               child: Padding(
                 padding: const EdgeInsets.all(16),
                 child: Row(
                   children: [
                     const Icon(Icons.info_outline, color: Colors.orange),
                     const SizedBox(width: 16),
                     Expanded(
                       child: Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                           Text(
                             '$duplicates assets are already registered.',
                             style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange),
                           ),
                           const Text(
                             'These will be skipped during import.',
                             style: TextStyle(color: Colors.black87),
                           ),
                         ],
                       ),
                     ),
                   ],
                 ),
               ),
             ),
           ],
           const Divider(height: 30),
           if (errors > 0)
             Card(
               color: Colors.red[50],
               child: ListTile(
                 leading: const Icon(Icons.error, color: Colors.red),
                 title: Text("$errors Blocking Errors"),
                 subtitle: const Text("Fix these in the Assets/Users tabs to proceed."),
               ),
             ),
            if (warnings > 0)
             Card(
               color: Colors.amber[50],
               child: ListTile(
                 leading: const Icon(Icons.warning, color: Colors.amber),
                 title: Text("$warnings Warnings"),
                 subtitle: const Text("Review these items before import."),
               ),
             ),
        ],
      ),
    );
  }
}
