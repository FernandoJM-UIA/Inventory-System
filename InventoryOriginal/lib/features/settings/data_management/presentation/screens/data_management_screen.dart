import 'package:flutter/material.dart';
import '../../../presentation/widgets/configuration_card.dart';
import '../../import_assignments/presentation/screens/import_screen.dart';

class DataManagementScreen extends StatelessWidget {
  const DataManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Data Management'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ConfigurationCard(
              title: 'Import Users',
              subtitle: 'Bulk upload users via CSV',
              icon: Icons.group_add,
              iconColor: Colors.indigo,
              onTap: () => _showImportDialog(context, 'Users'),
            ),
            ConfigurationCard(
              title: 'Import Assets',
              subtitle: 'Bulk upload assets via CSV',
              icon: Icons.inventory_2,
              iconColor: Colors.orange,
              onTap: () => _showImportDialog(context, 'Assets'),
            ),
            ConfigurationCard(
              title: 'Import Assignments',
              subtitle: 'Bulk assign assets',
              icon: Icons.assignment,
              iconColor: Colors.teal,
              onTap: () => _showImportDialog(context, 'Assignments'),
            ),
             const SizedBox(height: 12),
             Container(
               padding: const EdgeInsets.all(12),
               decoration: BoxDecoration(
                 color: Colors.amber[50],
                 borderRadius: BorderRadius.circular(8),
                 border: Border.all(color: Colors.amber[200]!),
               ),
               child: Row(
                 children: const [
                   Icon(Icons.warning_amber_rounded, color: Colors.amber),
                   SizedBox(width: 12),
                   Expanded(
                     child: Text(
                       'Proceed with caution.',
                       style: TextStyle(color: Colors.brown),
                     ),
                   ),
                 ],
               ),
             )
          ],
        ),
      ),
    );
  }

  void _showImportDialog(BuildContext context, String type) {
    if (type == 'Assignments') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ImportScreen()),
      );
      return;
    }
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Import $type'),
        content: const Text('This feature is currently under development.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
