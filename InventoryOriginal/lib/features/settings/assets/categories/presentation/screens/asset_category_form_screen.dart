import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/asset_category.dart';
import '../providers/asset_category_providers.dart';
import 'package:inventory_ibero/core/presentation/utils/form_utils.dart';
import 'package:inventory_ibero/core/presentation/services/notification_service.dart';

class AssetCategoryFormScreen extends ConsumerStatefulWidget {
  final AssetCategory? existingCategory;

  const AssetCategoryFormScreen({super.key, this.existingCategory});

  @override
  ConsumerState<AssetCategoryFormScreen> createState() => _AssetCategoryFormScreenState();
}

class _AssetCategoryFormScreenState extends ConsumerState<AssetCategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingCategory?.name ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      final name = _nameController.text.trim();

      try {
        if (widget.existingCategory != null) {
          final updated = widget.existingCategory!.copyWith(
            name: name,
          );
          await ref.read(assetCategoryListControllerProvider.notifier).updateCategory(updated);
        } else {
          final newCategory = AssetCategory(
            id: const Uuid().v4(),
            name: name,
          );
          await ref.read(assetCategoryListControllerProvider.notifier).createCategory(newCategory);
        }

        if (mounted) {
          final isEditing = widget.existingCategory != null;
          FormUtils.handleSuccess(
            context, 
            ref, 
            isEditing ? 'Asset category updated successfully' : 'Asset category created successfully'
          );
        }
      } catch (e) {
        if (mounted) {
          FormUtils.handleError(context, ref, 'Error: $e');
        }
      }
    }
  }

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.grey[600]),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE53935), width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(widget.existingCategory != null ? 'Edit Category' : 'New Category'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: _buildInputDecoration('Category Name', Icons.category),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a name';
                }
                return null;
              },
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE53935),
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  widget.existingCategory != null ? 'Update Category' : 'Save Category',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
