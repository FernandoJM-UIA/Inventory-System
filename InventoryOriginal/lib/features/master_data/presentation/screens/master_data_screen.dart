import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/master_data.dart';
import '../providers/master_data_providers.dart';
import '../controllers/master_data_controller.dart';

class MasterDataScreen extends StatelessWidget {
  const MasterDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Master Data Configuration'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Departments'),
              Tab(text: 'Buildings'),
              Tab(text: 'Sections'),
              Tab(text: 'Levels'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            MasterDataList(type: MasterDataType.department),
            MasterDataList(type: MasterDataType.building),
            MasterDataList(type: MasterDataType.section),
            MasterDataList(type: MasterDataType.level),
          ],
        ),
      ),
    );
  }
}

class MasterDataList extends ConsumerWidget {
  final MasterDataType type;

  const MasterDataList({super.key, required this.type});

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add ${type.name.toUpperCase()}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                ref.read(masterDataControllerProvider(type).notifier).add(
                      nameController.text.trim(),
                      descController.text.trim(),
                    );
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref, MasterData item) {
    final nameController = TextEditingController(text: item.name);
    final descController = TextEditingController(text: item.description);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit ${type.name.toUpperCase()}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                ref.read(masterDataControllerProvider(type).notifier).update(
                      item.id,
                      nameController.text.trim(),
                      descController.text.trim(),
                    );
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(masterDataControllerProvider(type));

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: Builder(
        builder: (context) {
          if (state is MasterDataLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is MasterDataError) {
            return Center(child: Text('Error: ${state.message}'));
          } else if (state is MasterDataLoaded) {
            if (state.items.isEmpty) {
              return const Center(child: Text('No items found.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.items.length,
              itemBuilder: (context, index) {
                final item = state.items[index];
                return Card(
                  child: ListTile(
                    title: Text(item.name),
                    subtitle: item.description != null ? Text(item.description!) : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _showEditDialog(context, ref, item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            ref.read(masterDataControllerProvider(type).notifier).delete(item.id);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
