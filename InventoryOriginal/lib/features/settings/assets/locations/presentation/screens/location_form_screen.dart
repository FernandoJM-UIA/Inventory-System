import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/location.dart';
import '../providers/location_providers.dart';
import 'package:inventory_ibero/core/presentation/utils/form_utils.dart';
import 'package:inventory_ibero/core/presentation/services/notification_service.dart';

class LocationFormScreen extends ConsumerStatefulWidget {
  final Location? existingLocation;

  const LocationFormScreen({super.key, this.existingLocation});

  @override
  ConsumerState<LocationFormScreen> createState() => _LocationFormScreenState();
}

class _LocationFormScreenState extends ConsumerState<LocationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingLocation?.name ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate()) {
      try {
        if (widget.existingLocation != null) {
          final updatedLocation = Location(
            id: widget.existingLocation!.id,
            name: _nameController.text.trim(),
            isActive: widget.existingLocation!.isActive,
          );
          await ref.read(locationListControllerProvider.notifier).updateLocation(updatedLocation);
        } else {
          await ref.read(locationListControllerProvider.notifier).addLocation(
            _nameController.text.trim(),
          );
        }
        if (mounted) {
          final isEditing = widget.existingLocation != null;
          FormUtils.handleSuccess(
            context,
            ref,
            isEditing ? 'Location updated successfully' : 'Location created successfully'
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
        title: Text(widget.existingLocation != null ? 'Edit Location' : 'Add Location'),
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
                        labelText: 'Location Name',
                        hintText: 'e.g. Main Warehouse',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        prefixIcon: const Icon(Icons.public),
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
                  widget.existingLocation != null ? 'Update Location' : 'Create Location',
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
