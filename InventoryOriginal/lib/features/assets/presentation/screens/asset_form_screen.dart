import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:inventory_ibero/features/settings/assets/units/presentation/providers/unit_providers.dart';
import 'package:inventory_ibero/features/settings/assets/locations/presentation/providers/location_providers.dart';
import 'package:inventory_ibero/features/settings/assets/categories/presentation/providers/asset_category_providers.dart';
import '../../../../core/presentation/widgets/app_image_widget.dart';
import '../../domain/entities/asset.dart';
import '../providers/asset_providers.dart';
import '../../../../core/services/scanner_service.dart';
import '../../../../core/presentation/widgets/searchable_selection_sheet.dart';
import '../../../../features/auth/domain/entities/user.dart';
import '../../../../features/user_management/presentation/providers/user_providers.dart';
import '../../../../features/user_management/presentation/controllers/user_controller.dart';

class AssetFormScreen extends ConsumerStatefulWidget {
  final Asset? existingAsset;
  final String? initialUiaNumber;

  const AssetFormScreen({super.key, this.existingAsset, this.initialUiaNumber});

  @override
  ConsumerState<AssetFormScreen> createState() => _AssetFormScreenState();
}

class _AssetFormScreenState extends ConsumerState<AssetFormScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _nameController;
  late TextEditingController _serialController;
  late TextEditingController _uiaController;
  late TextEditingController _notesController;
  late TextEditingController _assignedUserController;
  
  String? _selectedCategory;
  String? _selectedLocation;
  String? _selectedUnit;
  AssetStatus _selectedStatus = AssetStatus.available;
  String? _selectedImagePath;
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();



  // Animation for Toast
  late AnimationController _toastController;
  late Animation<double> _toastAnimation;
  OverlayEntry? _toastEntry;

  @override
  void initState() {
    super.initState();
    final asset = widget.existingAsset;
    _nameController = TextEditingController(text: asset?.name ?? '');
    _serialController = TextEditingController(text: asset?.serialNumber ?? '');
    _uiaController = TextEditingController(text: asset?.uiaNumber ?? widget.initialUiaNumber ?? '');
    _notesController = TextEditingController(text: asset?.customNotes ?? '');
    _assignedUserController = TextEditingController(text: asset?.assignedUserId ?? '');
    
    _selectedCategory = asset?.categoryId;
    _selectedLocation = asset?.locationId;
    _selectedUnit = asset?.unitOfMeasureId;
    if (asset != null) {
      _selectedStatus = asset.status;
    }

    _toastController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _toastAnimation = CurvedAnimation(
      parent: _toastController,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _serialController.dispose();
    _uiaController.dispose();
    _notesController.dispose();
    _assignedUserController.dispose();
    _toastController.dispose();
    _removeToast();
    super.dispose();
  }

  void _showToast(String message, {bool isSuccess = true}) {
    _removeToast();
    setState(() {
      // Toast message updated via closure in OverlayEntry
    });

    _toastEntry = OverlayEntry(
      builder: (context) => Positioned(
        bottom: 40,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: ScaleTransition(
            scale: _toastAnimation,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isSuccess ? Icons.check_circle : Icons.error,
                    color: isSuccess ? Colors.green : const Color(0xFFE53935),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      message,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_toastEntry!);
    _toastController.forward();

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        _toastController.reverse().then((_) => _removeToast());
      }
    });
  }

  void _removeToast() {
    _toastEntry?.remove();
    _toastEntry = null;
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () {
                  _getImage(ImageSource.gallery);
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Camera'),
                onTap: () {
                  _getImage(ImageSource.camera);
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _getImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1920,
      );
      if (image != null) {
        setState(() {
          _selectedImagePath = image.path;
        });
      }
    } catch (e) {
      _showToast('Failed to pick image: $e', isSuccess: false);
    }
  }



  Future<void> _scanUiaNumber() async {
    final code = await ScannerService().scanBarcode(context);
    if (code != null) {
      setState(() {
        _uiaController.text = code;
      });
    }
  }

  Future<void> _saveAsset() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please correct the errors in the form"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final controller = ref.read(assetControllerProvider.notifier);
    final isEditing = widget.existingAsset != null;

    final asset = Asset(
      id: widget.existingAsset?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      serialNumber: _serialController.text.trim(),
      uiaNumber: _uiaController.text.trim(),
      categoryId: _selectedCategory!,
      locationId: _selectedLocation!,
      unitOfMeasureId: _selectedUnit!,
      status: _selectedStatus,
      customNotes: _notesController.text.trim(),
      createdAt: widget.existingAsset?.createdAt ?? DateTime.now(),
      assignedUserId: _assignedUserController.text.trim().isEmpty ? null : _assignedUserController.text.trim(),
      assignedDate: widget.existingAsset?.assignedDate ?? (_selectedStatus == AssetStatus.assigned ? DateTime.now() : null),
      imageUrl: _selectedImagePath ?? (widget.existingAsset?.imageUrl ?? ''),
    );

    try {
      if (isEditing) {
        await controller.updateAsset(asset);
      } else {
        await controller.addAsset(asset);
      }

      if (mounted) {
        _showToast(isEditing ? "Asset updated successfully" : "Asset created successfully");
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        // Map common technical errors to friendly messages
        String message = e.toString();
        if (message.contains('category_id') && message.contains('uuid')) {
          message = "Please select a valid category.";
        } else if (message.contains('location_id') && message.contains('uuid')) {
          message = "Please select a valid location.";
        } else if (message.contains('uia_number') && message.contains('taken')) {
          message = "This UIA Number is already in use.";
        } else if (message.contains('422')) {
          message = "Check the form for missing or invalid data.";
        } else if (message.contains('image')) {
          message = "Error uploading image. Please check the file format.";
        }

        _showToast(message, isSuccess: false);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
    final state = ref.watch(assetControllerProvider);
    final categoriesAsync = ref.watch(assetCategoryListControllerProvider);
    final locationsAsync = ref.watch(locationListControllerProvider);
    final unitsAsync = ref.watch(unitListControllerProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.existingAsset != null ? "Edit Asset" : "Add Asset",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: (state.isLoading || _isLoading)
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Image Upload Area
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey[200]!,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          children: [
                            // Main Preview
                            Positioned.fill(
                              child: AppImageWidget(
                                imageUrl: _selectedImagePath ?? widget.existingAsset?.imageUrl,
                                type: AppImageType.asset,
                                fit: BoxFit.cover,
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            // Overlay Gradient (only if no image or to make the icon pop)
                            if (_selectedImagePath == null && (widget.existingAsset?.imageUrl.isEmpty ?? true))
                              Positioned.fill(
                                child: Container(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(alpha: 0.1),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: const Icon(Icons.camera_alt, size: 32, color: Color(0xFFE53935)),
                                        ),
                                        const SizedBox(height: 12),
                                        const Text(
                                          "Tap to upload image",
                                          style: TextStyle(
                                            color: Colors.black54,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                             // Small Edit Indicator if image exists
                             if (_selectedImagePath != null || (widget.existingAsset?.imageUrl.isNotEmpty ?? false))
                               Positioned(
                                 bottom: 12,
                                 right: 12,
                                 child: Container(
                                   padding: const EdgeInsets.all(8),
                                   decoration: BoxDecoration(
                                     color: Colors.black.withValues(alpha: 0.5),
                                     shape: BoxShape.circle,
                                   ),
                                   child: const Icon(Icons.edit, size: 16, color: Colors.white),
                                 ),
                               ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Form Fields
                  TextFormField(
                    controller: _nameController,
                    decoration: _buildInputDecoration("Asset Name", Icons.inventory_2),
                    validator: (value) => value == null || value.trim().isEmpty ? "Name is required" : null,
                  ),
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _serialController,
                          decoration: _buildInputDecoration("Serial Number (Optional)", Icons.qr_code),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _uiaController,
                          decoration: _buildInputDecoration("UIA Number", Icons.barcode_reader).copyWith(
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.qr_code_scanner, color: Color(0xFFE53935)),
                              onPressed: _scanUiaNumber,
                            ),
                          ),
                          validator: (value) => value == null || value.trim().isEmpty ? "UIA is required" : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  InputDecorator(
                    decoration: _buildInputDecoration("Category", Icons.category),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButtonFormField<String>(
                        value: categoriesAsync.when(
                          data: (cats) => cats.any((c) => c.id == _selectedCategory) ? _selectedCategory : null,
                          loading: () => null,
                          error: (_, __) => null,
                        ),
                        validator: (value) => value == null || value.isEmpty ? "Please select a category" : null,
                        decoration: const InputDecoration(border: InputBorder.none),
                        hint: const Text("Select Category"),
                        isExpanded: true,
                        items: categoriesAsync.when(
                          data: (categories) => categories
                              .where((s) => s.isActive)
                              .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                              .toList(),
                          loading: () => [],
                          error: (_, __) => [],
                        ),
                        onChanged: (val) => setState(() => _selectedCategory = val),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  InputDecorator(
                    decoration: _buildInputDecoration("Location", Icons.place),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButtonFormField<String>(
                        value: locationsAsync.when(
                          data: (locs) => locs.any((l) => l.id == _selectedLocation) ? _selectedLocation : null,
                          loading: () => null,
                          error: (_, __) => null,
                        ),
                        validator: (value) => value == null || value.isEmpty ? "Please select a location" : null,
                        decoration: const InputDecoration(border: InputBorder.none),
                        hint: const Text("Select Location"),
                        isExpanded: true,
                        items: locationsAsync.when(
                          data: (locations) => locations
                              .where((l) => l.isActive)
                              .map((l) => DropdownMenuItem(value: l.id, child: Text(l.name)))
                              .toList(),
                          loading: () => [],
                          error: (_, __) => [],
                        ),
                        onChanged: (val) => setState(() => _selectedLocation = val),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  InputDecorator(
                    decoration: _buildInputDecoration("Unit of Measure", Icons.straighten),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButtonFormField<String>(
                        value: unitsAsync.when(
                          data: (units) => units.any((u) => u.id == _selectedUnit) ? _selectedUnit : null,
                          loading: () => null,
                          error: (_, __) => null,
                        ),
                        validator: (value) => value == null || value.isEmpty ? "Please select a unit" : null,
                        decoration: const InputDecoration(border: InputBorder.none),
                        hint: const Text("Select Unit"),
                        isExpanded: true,
                        items: unitsAsync.when(
                          data: (units) => units
                              .where((u) => u.isActive)
                              .map((u) => DropdownMenuItem(value: u.id, child: Text(u.name)))
                              .toList(),
                          loading: () => [],
                          error: (_, __) => [],
                        ),
                        onChanged: (val) => setState(() => _selectedUnit = val),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  InputDecorator(
                    decoration: _buildInputDecoration("Status", Icons.info_outline),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<AssetStatus>(
                        value: AssetStatus.values.contains(_selectedStatus) ? _selectedStatus : null,
                        isDense: true,
                        isExpanded: true,
                        items: AssetStatus.values.map((s) => DropdownMenuItem(
                          value: s, 
                          child: Text(s.toString().split('.').last.toUpperCase()),
                        )).toList(),
                        onChanged: (val) => setState(() => _selectedStatus = val ?? AssetStatus.available),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                     if (_selectedStatus == AssetStatus.assigned) ...[
                       Consumer(
                         builder: (context, ref, child) {
                           final userState = ref.watch(userControllerProvider);
                           
                           return InkWell(
                             onTap: () {
                               if (userState is UserLoaded) {
                                 showModalBottomSheet(
                                   context: context,
                                   isScrollControlled: true,
                                   backgroundColor: Colors.transparent,
                                   builder: (context) => SearchableSelectionSheet<User>(
                                     title: 'Assign User',
                                     items: userState.users,
                                     itemLabelBuilder: (user) => '${user.firstName} ${user.lastName}',
                                     searchPredicate: (user, query) => 
                                         user.firstName.toLowerCase().contains(query.toLowerCase()) || 
                                         user.lastName.toLowerCase().contains(query.toLowerCase()) ||
                                         user.email.toLowerCase().contains(query.toLowerCase()),
                                     onSelected: (user) {
                                       setState(() {
                                         _assignedUserController.text = user.id; 
                                       });
                                     },
                                     itemBuilder: (user) => ListTile(
                                         leading: CircleAvatar(
                                           backgroundImage: user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
                                           child: user.photoUrl == null ? Text(user.firstName[0]) : null,
                                         ),
                                         title: Text('${user.firstName} ${user.lastName}'),
                                         subtitle: Text(user.email),
                                         trailing: _assignedUserController.text == user.id ? const Icon(Icons.check, color: Colors.green) : null,
                                     ),
                                   ),
                                 );
                               } else {
                                 ref.read(userControllerProvider.notifier).loadUsers();
                                 _showToast("Loading users...", isSuccess: false);
                               }
                             },
                             child: IgnorePointer(
                               child: TextFormField(
                                 controller: _assignedUserController,
                                 decoration: _buildInputDecoration("Assigned User", Icons.person_search).copyWith(
                                    hintText: "Tap to search user...",
                                    suffixIcon: const Icon(Icons.arrow_drop_down),
                                 ),
                                 validator: (value) => value == null || value.isEmpty ? "Required when assigned" : null,
                               ),
                             ),
                           );
                         },
                       ),
                       const SizedBox(height: 16),
                     ],

                  TextFormField(
                    controller: _notesController,
                    decoration: _buildInputDecoration("Custom Notes", Icons.note),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 32),

                  // Save Button
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _saveAsset,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE53935),
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: const Color(0xFFE53935).withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        widget.existingAsset != null ? "Update Asset" : "Save Asset",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40), // Space for toast
                ],
              ),
            ),
    );
  }
}
