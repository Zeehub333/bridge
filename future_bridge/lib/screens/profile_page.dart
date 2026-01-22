import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../utils/constants.dart';
import '../services/database_helper.dart';
import '../providers/theme_provider.dart';

class ProfilePage extends StatefulWidget {
  final int userId;
  final String userName;
  final String userRole;

  const ProfilePage({
    super.key,
    required this.userId,
    required this.userName,
    required this.userRole,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final DatabaseHelper _db = DatabaseHelper();
  Map<String, dynamic>? _userData;
  Map<String, dynamic>? _roleData;
  bool _isLoading = true;
  bool _isEditing = false;
  String? _profilePicturePath;
  String? _logoPath;
  Color _primaryColor = AppConstants.primaryColor;
  Color _secondaryColor = const Color(0xFF1e293b);

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _bioController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _industryController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _websiteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final result = await _db.query(
        'SELECT * FROM users WHERE id = @id',
        params: {'id': widget.userId},
      );
      if (result.isNotEmpty) {
        _userData = result.first.toColumnMap();
        _nameController.text = _userData?['full_name'] ?? '';
        _emailController.text = _userData?['email'] ?? '';
        _phoneController.text = _userData?['phone'] ?? '';
      }

      // Load role-specific data
      if (widget.userRole == 'student') {
        final studentResult = await _db.query(
          'SELECT bio, profile_picture FROM students WHERE user_id = @id',
          params: {'id': widget.userId},
        );
        if (studentResult.isNotEmpty) {
          _roleData = studentResult.first.toColumnMap();
          _bioController.text = _roleData?['bio'] ?? '';
          _profilePicturePath = _roleData?['profile_picture'];
        }
      } else if (widget.userRole == 'company') {
        final companyResult = await _db.query(
          'SELECT * FROM companies WHERE user_id = @id',
          params: {'id': widget.userId},
        );
        if (companyResult.isNotEmpty) {
          _roleData = companyResult.first.toColumnMap();
          _companyNameController.text = _roleData?['company_name'] ?? '';
          _industryController.text = _roleData?['industry'] ?? '';
          _descriptionController.text = _roleData?['description'] ?? '';
          _websiteController.text = _roleData?['website'] ?? '';
          _logoPath = _roleData?['logo'];
          if (_roleData?['primary_color'] != null) {
            _primaryColor = _hexToColor(_roleData?['primary_color']);
          }
          if (_roleData?['secondary_color'] != null) {
            _secondaryColor = _hexToColor(_roleData?['secondary_color']);
          }
        }
      }

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('Error loading user: $e');
      setState(() => _isLoading = false);
    }
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  String _colorToHex(Color color) {
    return '#${color.value.toRadixString(16).substring(2)}';
  }

  Future<void> _pickImage({bool isLogo = false}) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        String? imagePath = result.files.first.path;

        if (imagePath != null) {
          setState(() {
            if (isLogo) {
              _logoPath = imagePath;
            } else {
              _profilePicturePath = imagePath;
            }
          });
          // Save to database
          if (widget.userRole == 'student' && !isLogo) {
            await _db.query(
              'UPDATE students SET profile_picture = @path WHERE user_id = @id',
              params: {'path': imagePath, 'id': widget.userId},
            );
          } else if (widget.userRole == 'company' && isLogo) {
            await _db.query(
              'UPDATE companies SET logo = @path WHERE user_id = @id',
              params: {'path': imagePath, 'id': widget.userId},
            );
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم تحديث الصورة'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في اختيار الصورة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    try {
      await _db.query(
        'UPDATE users SET full_name = @name, phone = @phone WHERE id = @id',
        params: {
          'id': widget.userId,
          'name': _nameController.text,
          'phone': _phoneController.text,
        },
      );

      if (widget.userRole == 'student') {
        await _db.query(
          'UPDATE students SET bio = @bio WHERE user_id = @id',
          params: {'id': widget.userId, 'bio': _bioController.text},
        );
      } else if (widget.userRole == 'company') {
        await _db.query(
          '''UPDATE companies SET company_name = @name, industry = @industry, 
             description = @desc, website = @web, primary_color = @primary, secondary_color = @secondary 
             WHERE user_id = @id''',
          params: {
            'id': widget.userId,
            'name': _companyNameController.text,
            'industry': _industryController.text,
            'desc': _descriptionController.text,
            'web': _websiteController.text,
            'primary': _colorToHex(_primaryColor),
            'secondary': _colorToHex(_secondaryColor),
          },
        );
      }

      setState(() => _isEditing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ التغييرات'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل في حفظ التغييرات: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showColorPicker({required bool isPrimary}) {
    Color selectedColor = isPrimary ? _primaryColor : _secondaryColor;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isPrimary ? 'اللون الرئيسي' : 'اللون الثانوي'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: selectedColor,
            onColorChanged: (color) => selectedColor = color,
            pickerAreaHeightPercent: 0.8,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                if (isPrimary) {
                  _primaryColor = selectedColor;
                } else {
                  _secondaryColor = selectedColor;
                }
              });
              Navigator.pop(ctx);
            },
            child: const Text('اختيار'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Profile Picture/Logo
          _buildAvatarSection(),
          const SizedBox(height: 16),

          // Dark Mode Toggle
          Card(
            child: ListTile(
              leading: Icon(
                context.watch<ThemeProvider>().isDarkMode
                    ? Icons.dark_mode
                    : Icons.light_mode,
                color: AppConstants.primaryColor,
              ),
              title: const Text('الوضع الليلي'),
              trailing: Switch(
                value: context.watch<ThemeProvider>().isDarkMode,
                onChanged: (value) =>
                    context.read<ThemeProvider>().toggleTheme(),
                activeColor: AppConstants.primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (!_isEditing) ...[
            Text(
              widget.userRole == 'company'
                  ? (_companyNameController.text.isNotEmpty
                        ? _companyNameController.text
                        : _nameController.text)
                  : _nameController.text,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(_getRoleLabel(), style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            _buildInfoCard(),
            if (widget.userRole == 'company') ...[
              const SizedBox(height: 16),
              _buildDesignPreview(),
            ],
          ] else ...[
            _buildEditForm(),
          ],

          const SizedBox(height: 24),
          if (!_isEditing)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.edit),
                label: const Text('تعديل الملف الشخصي'),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _isEditing = false),
                    child: const Text('إلغاء'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('حفظ'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildAvatarSection() {
    final imagePath = widget.userRole == 'company'
        ? _logoPath
        : _profilePicturePath;

    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        GestureDetector(
          onTap: () => _pickImage(isLogo: widget.userRole == 'company'),
          child: CircleAvatar(
            radius: 60,
            backgroundColor: AppConstants.primaryColor.withOpacity(0.2),
            backgroundImage: imagePath != null && imagePath.isNotEmpty
                ? (imagePath.startsWith('/') || imagePath.startsWith('C:')
                          ? FileImage(File(imagePath))
                          : null)
                      as ImageProvider?
                : null,
            child: imagePath == null || imagePath.isEmpty
                ? Text(
                    widget.userName.isNotEmpty
                        ? widget.userName[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      fontSize: 48,
                      color: AppConstants.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
        ),
        CircleAvatar(
          radius: 18,
          backgroundColor: AppConstants.primaryColor,
          child: IconButton(
            icon: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
            onPressed: () => _pickImage(isLogo: widget.userRole == 'company'),
          ),
        ),
      ],
    );
  }

  Widget _buildDesignPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.palette, color: AppConstants.primaryColor),
                SizedBox(width: 8),
                Text(
                  'الهوية البصرية',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        height: 50,
                        decoration: BoxDecoration(
                          color: _primaryColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'اللون الرئيسي',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        height: 50,
                        decoration: BoxDecoration(
                          color: _secondaryColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'اللون الثانوي',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildInfoRow(
              Icons.email,
              'البريد الإلكتروني',
              _emailController.text,
            ),
            const Divider(),
            _buildInfoRow(
              Icons.phone,
              'رقم الهاتف',
              _phoneController.text.isEmpty
                  ? 'غير محدد'
                  : _phoneController.text,
            ),
            const Divider(),
            _buildInfoRow(Icons.person, 'نوع الحساب', _getRoleLabel()),
            if (widget.userRole == 'company' &&
                _websiteController.text.isNotEmpty) ...[
              const Divider(),
              _buildInfoRow(Icons.web, 'الموقع', _websiteController.text),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppConstants.primaryColor),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              Text(value, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEditForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'الاسم الكامل',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              enabled: false,
              decoration: const InputDecoration(
                labelText: 'البريد الإلكتروني',
                prefixIcon: Icon(Icons.email),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
            ),

            // Student-specific fields
            if (widget.userRole == 'student') ...[
              const SizedBox(height: 16),
              TextField(
                controller: _bioController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'نبذة عني (للسيرة الذاتية)',
                  hintText: 'اكتب نبذة مختصرة عن نفسك، خبراتك، وما يميزك...',
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
            ],

            // Company-specific fields
            if (widget.userRole == 'company') ...[
              const SizedBox(height: 16),
              TextField(
                controller: _companyNameController,
                decoration: const InputDecoration(
                  labelText: 'اسم الشركة',
                  prefixIcon: Icon(Icons.business),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _industryController,
                decoration: const InputDecoration(
                  labelText: 'مجال العمل',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'نبذة عن الشركة',
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _websiteController,
                decoration: const InputDecoration(
                  labelText: 'الموقع الإلكتروني',
                  prefixIcon: Icon(Icons.web),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              // Color pickers
              const Text(
                'الهوية البصرية',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _showColorPicker(isPrimary: true),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: _primaryColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text('اللون الرئيسي'),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => _showColorPicker(isPrimary: false),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: _secondaryColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text('اللون الثانوي'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getRoleLabel() {
    switch (widget.userRole) {
      case 'student':
        return 'طالب';
      case 'college':
        return 'كلية';
      case 'company':
        return 'شركة';
      default:
        return '';
    }
  }
}
