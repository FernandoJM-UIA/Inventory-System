import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/unit_of_measure.dart';
import '../providers/unit_providers.dart';
import 'package:inventory_ibero/core/presentation/utils/form_utils.dart';
import 'package:inventory_ibero/core/presentation/services/notification_service.dart';

class UnitFormScreen extends ConsumerStatefulWidget {
  final UnitOfMeasure? existingUnit;

  const UnitFormScreen({super.key, this.existingUnit});

  @override
  ConsumerState<UnitFormScreen> createState() => _UnitFormScreenState();
}

class _UnitFormScreenState extends ConsumerState<UnitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _abbreviationController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingUnit?.name ?? '');
    _abbreviationController = TextEditingController(text: widget.existingUnit?.abbreviation ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _abbreviationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate()) {
      try {
        if (widget.existingUnit != null) {
          final updatedUnit = UnitOfMeasure(
            id: widget.existingUnit!.id,
            name: _nameController.text.trim(),
            abbreviation: _abbreviationController.text.trim(),
            isActive: widget.existingUnit!.isActive,
          );
          await ref.read(unitListControllerProvider.notifier).updateUnit(updatedUnit);
        } else {
          await ref.read(unitListControllerProvider.notifier).addUnit(
            _nameController.text.trim(),
            _abbreviationController.text.trim(),
          );
        }
        if (mounted) {
          final isEditing = widget.existingUnit != null;
          FormUtils.handleSuccess(
            context,
            ref,
            isEditing ? 'Unit of measure updated successfully' : 'Unit of measure created successfully'
          );
        }
      } catch (e) {
        if (mounted) {
          FormUtils.handleError(context, ref, 'Error: $e');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(widget.existingUnit != null ? 'Edit Unit' : 'Add Unit'),
        backgroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Unit Name',
                        hintText: 'e.g. Kilogram',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.label_outline),
                      ),
                      validator: (value) {
                        return (value == null || value.isEmpty) ? 'Required' : null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _abbreviationController,
                      decoration: InputDecoration(
                        labelText: 'Abbreviation',
                        hintText: 'e.g. kg',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.short_text),
                      ),
                       validator: (value) {
                        return (value == null || value.isEmpty) ? 'Required' : null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE53935),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  widget.existingUnit != null ? 'Update Unit' : 'Create Unit',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
