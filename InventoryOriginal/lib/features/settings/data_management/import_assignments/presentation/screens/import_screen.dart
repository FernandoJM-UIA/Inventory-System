import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../../core/presentation/widgets/processing_overlay.dart';
import '../providers/import_controller.dart';
import 'preview_screen.dart';

class ImportScreen extends ConsumerWidget {
  const ImportScreen({super.key});

  Future<void> _pickFile(BuildContext context, WidgetRef ref) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xls', 'xlsx'],
        withData: true,
      );

      if (result != null) {
        Uint8List? fileBytes = result.files.first.bytes;

        if (fileBytes != null) {
          // Trigger Logic
          await ref.read(importControllerProvider.notifier).loadFile(fileBytes);
          
          if (context.mounted) {
             final state = ref.read(importControllerProvider);
             if (state.hasValue && !state.hasError) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PreviewScreen()));
             } else if (state.hasError) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text("Import Failed: ${state.error ?? 'Unknown'}"), 
                  backgroundColor: Colors.red
                ));
             }
          }
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error picking file: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(importControllerProvider);
    final isLoading = state.isLoading;

    return ProcessingOverlay(
      isVisible: isLoading,
      title: 'Analyzing File...',
      messages: const ['Reading Excel data...', 'Identifying users...', 'Validating assets...', 'Preparing preview...'],
      child: Scaffold(
        appBar: AppBar(title: const Text('Import Assignments'), centerTitle: true),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.upload_file, size: 80, color: Colors.indigo),
              const SizedBox(height: 20),
              const Text(
                "Select Excel File (.xls)",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: isLoading ? null : () => _pickFile(context, ref),
                icon: const Icon(Icons.folder_open),
                label: const Text("Browse Files"),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              ),
               const SizedBox(height: 20),
               if (state.hasError)
                 Padding(
                   padding: const EdgeInsets.all(16.0),
                   child: Text(
                     "Error: ${state.error}",
                     style: const TextStyle(color: Colors.red),
                     textAlign: TextAlign.center,
                   ),
                 )
            ],
          ),
        ),
      ),
    );
  }
}
