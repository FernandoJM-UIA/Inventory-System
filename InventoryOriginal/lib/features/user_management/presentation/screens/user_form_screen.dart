import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/auth/data/models/user_model.dart';
import 'package:inventory_ibero/features/settings/users/departments/presentation/providers/department_providers.dart';
import 'package:inventory_ibero/features/settings/users/buildings/presentation/providers/building_providers.dart';
import 'package:inventory_ibero/features/settings/users/levels/presentation/providers/level_providers.dart';
import '../providers/user_providers.dart';

class UserFormScreen extends ConsumerStatefulWidget {
  final User? user;

  const UserFormScreen({super.key, this.user});

  @override
  ConsumerState<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends ConsumerState<UserFormScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _employeeNumberController;
  late TextEditingController _passwordController;
  
  UserRole _selectedRole = UserRole.employee;
  String? _selectedDepartment;
  String? _selectedBuilding;

  String? _selectedLevel;
  String? _selectedImagePath;

  final ImagePicker _picker = ImagePicker();

  // Animation for Toast
  late AnimationController _toastController;
  late Animation<double> _toastAnimation;
  OverlayEntry? _toastEntry;
  
  bool get isEditing => widget.user != null;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _firstNameController = TextEditingController(text: user?.firstName ?? '');
    _lastNameController = TextEditingController(text: user?.lastName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _employeeNumberController = TextEditingController(text: user?.employeeNumber ?? '');
    _passwordController = TextEditingController();
    
    if (user != null) {
      _selectedRole = user.role;
      _selectedDepartment = user.departmentId;
      _selectedBuilding = user.buildingId;
      _selectedLevel = user.levelId;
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
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _employeeNumberController.dispose();
    _passwordController.dispose();
    _toastController.dispose();
    _removeToast();
    super.dispose();
  }

  void _showToast(String message, {bool isSuccess = true}) {
    _removeToast();
    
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      _showToast("Please check the fields", isSuccess: false);
      return;
    }
  
    final isEditing = widget.user != null;

    final user = UserModel(
      id: isEditing ? widget.user!.id : const Uuid().v4(),
      email: _emailController.text.trim(),
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      role: _selectedRole,
      employeeNumber: _selectedRole == UserRole.employee 
          ? _employeeNumberController.text.trim().isEmpty ? null : _employeeNumberController.text.trim()
          : null,
      departmentId: _selectedDepartment,
      buildingId: _selectedBuilding,
      levelId: _selectedLevel,
      isActive: widget.user?.isActive ?? true,
      photoUrl: _selectedImagePath ?? widget.user?.photoUrl,
      password: isEditing ? null : _passwordController.text,
    );

    // We pass the password for new users. 
    // In a real app, we'd add it to the UserModel or a separate Request object.
    // For now, since UserController.createUser expects User, we'll ensure the backend 
    // gets it if we're using a custom toRequestJson or similar.
    // Actually, I should probably update the model to include password if it's for creation.

    try {
      if (isEditing) {
        await ref.read(userControllerProvider.notifier).updateUser(user);
      } else {
        await ref.read(userControllerProvider.notifier).createUser(user);
      }
      
      if (mounted) {
        _showToast(isEditing ? 'User updated successfully' : 'User created successfully');
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        _showToast('Error: $e', isSuccess: false);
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
        title: Text(
          widget.user != null ? 'Edit User' : 'New User',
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
        actions: [
          if (widget.user != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Deactivate User?'),
                    content: const Text('This user will be soft deleted.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Deactivate', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await ref.read(userControllerProvider.notifier).deleteUser(widget.user!.id);
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                }
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Profile Picture Upload Area
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        image: _selectedImagePath != null
                            ? DecorationImage(
                                image: FileImage(File(_selectedImagePath!)),
                                fit: BoxFit.cover,
                              )
                            : (widget.user?.photoUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(widget.user!.photoUrl!),
                                    fit: BoxFit.cover,
                                  )
                                : null),
                      ),
                      child: (_selectedImagePath == null && widget.user?.photoUrl == null)
                          ? const Icon(Icons.person, size: 60, color: Colors.grey)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE53935),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt, size: 20, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                "Tap to upload photo",
                style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 32),

            // Identity
            Text("Identity",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                )),
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _firstNameController,
                    decoration: _buildInputDecoration('First Name', Icons.person_outline),
                    validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _lastNameController,
                    decoration: _buildInputDecoration('Last Name', Icons.person_outline),
                    validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              decoration: _buildInputDecoration('Email', Icons.email_outlined),
              validator: (v) => v?.isEmpty == true ? 'Required' : null,
              keyboardType: TextInputType.emailAddress,
            ),
            if (!isEditing) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: _buildInputDecoration('Password', Icons.lock_outline),
                obscureText: true,
                validator: (v) => (v == null || v.length < 8) ? 'Minimum 8 characters' : null,
              ),
            ],
            if (_selectedRole == UserRole.employee) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _employeeNumberController,
                decoration: _buildInputDecoration('Employee Number (Optional)', Icons.badge_outlined),
              ),
            ],
            const SizedBox(height: 24),

            // Organization
            Text("Organization",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                )),
            const SizedBox(height: 16),
            
            InputDecorator(
              decoration: _buildInputDecoration('Role', Icons.badge_outlined),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<UserRole>(
                  value: _selectedRole,
                  isDense: true,
                  isExpanded: true,
                  items: UserRole.values.map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(role.toString().split('.').last.toUpperCase()),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedRole = val!),
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Departments Dropdown
            Consumer(
              builder: (context, ref, child) {
                final departmentsState = ref.watch(departmentListControllerProvider);
                final items = departmentsState.maybeWhen(
                  data: (list) => list.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
                  orElse: () => <DropdownMenuItem<String>>[],
                );
                
                // Ensure selected value exists in items
                final effectiveValue = items.any((item) => item.value == _selectedDepartment) ? _selectedDepartment : null;

                return InputDecorator(
                  decoration: _buildInputDecoration('Department', Icons.business),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: effectiveValue,
                      isDense: true,
                      isExpanded: true,
                      hint: const Text("Select Department"),
                      items: items,
                      onChanged: (val) => setState(() => _selectedDepartment = val),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            
            // Buildings Dropdown
            Consumer(
              builder: (context, ref, child) {
                final buildingsState = ref.watch(buildingListControllerProvider);
                final items = buildingsState.maybeWhen(
                  data: (list) => list.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
                  orElse: () => <DropdownMenuItem<String>>[],
                );

                 // Ensure selected value exists in items
                final effectiveValue = items.any((item) => item.value == _selectedBuilding) ? _selectedBuilding : null;

                return InputDecorator(
                  decoration: _buildInputDecoration('Building', Icons.location_city),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: effectiveValue,
                      isDense: true,
                      isExpanded: true,
                       hint: const Text("Select Building"),
                      items: items,
                      onChanged: (val) => setState(() => _selectedBuilding = val),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            
            // Levels Dropdown
            Consumer(
              builder: (context, ref, child) {
                final levelsState = ref.watch(levelListControllerProvider);
                final items = levelsState.maybeWhen(
                  data: (list) => list.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
                  orElse: () => <DropdownMenuItem<String>>[],
                );

                 // Ensure selected value exists in items
                final effectiveValue = items.any((item) => item.value == _selectedLevel) ? _selectedLevel : null;

                return InputDecorator(
                  decoration: _buildInputDecoration('Level', Icons.layers),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: effectiveValue,
                      isDense: true,
                      isExpanded: true,
                       hint: const Text("Select Level"),
                      items: items,
                      onChanged: (val) => setState(() => _selectedLevel = val),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            
            // Save Button
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _submit,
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
                  widget.user != null ? 'Update User' : 'Save User',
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
