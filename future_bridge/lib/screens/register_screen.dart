import 'package:flutter/material.dart';
import 'dart:math';
import '../services/auth_service.dart';
import '../services/email_service.dart';
import '../utils/constants.dart';
import '../utils/university_data.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Basic Info
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  // Student Specific
  final _studentNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _studentPhoneController = TextEditingController();
  final _studentAddressController = TextEditingController();
  String? _selectedEnrollmentYear;
  String _selectedGender = 'ذكر';
  DateTime? _dateOfBirth;

  // College Specific
  final _collegeNameController = TextEditingController();
  String? _selectedCollegeUniversity;
  final _deanController = TextEditingController();
  final _collegePhoneController = TextEditingController();
  final _collegeAddressController = TextEditingController();
  String? _selectedCollegeEstYear;
  final _majorInputController = TextEditingController();
  List<String> _collegeMajors = [];

  // Company Specific
  final _companyNameController = TextEditingController();
  final _companyTypeController = TextEditingController();
  final _crController = TextEditingController();
  final _taxController = TextEditingController();
  final _companyPhoneController = TextEditingController();
  final _companyAddressController = TextEditingController();
  String? _selectedCompanyEstYear;
  final _employeesController = TextEditingController();

  // Selections for Student Academic Info
  final List<Map<String, dynamic>> _allUniversities = UniversityData.allUniversities;
  List<dynamic> _colleges = [];
  List<dynamic> _majors = [];
  List<String> _years = [];
  String? _selectedUniversityName;
  String? _selectedCollegeName;
  String? _selectedMajorName;
  String? _selectedYear;

  String _selectedRole = 'student';
  bool _isLoading = false;
  
  final AuthService _authService = AuthService();
  final EmailService _emailService = EmailService();
  String? _generatedOtp;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء حساب جديد'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Account Type Selection (Radio Buttons)
                const Text(
                  'نوع الحساب',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _roleRadioButton('طالب', 'student'),
                    _roleRadioButton('كلية', 'college'),
                    _roleRadioButton('شركة', 'company'),
                  ],
                ),
                const Divider(height: 48),

                // 2. Shared Account Credentials
                const Text(
                  'بيانات الدخول',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDecoration('البريد الإلكتروني'),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'مطلوب';
                    if (!value.contains('@')) return 'بريد غير صالح';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: _inputDecoration('كلمة المرور'),
                  validator: (value) => value?.isEmpty ?? true ? 'مطلوب' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: _inputDecoration('تأكيد كلمة المرور'),
                  validator: (value) {
                    if (value != _passwordController.text) return 'غير متطابقة';
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                // 3. Role-Specific Profile Fields
                Text(
                  _selectedRole == 'student' ? 'بيانات الطالب' : 
                  _selectedRole == 'college' ? 'بيانات الكلية' : 'بيانات الشركة',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildRoleSpecificFields(),

                const SizedBox(height: 40),

                ElevatedButton(
                  onPressed: _isLoading ? null : _handleRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('تسجيل الحساب', style: TextStyle(fontSize: 18)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleRadioButton(String label, String value) {
    return InkWell(
      onTap: () => setState(() => _selectedRole = value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Radio<String>(
            value: value,
            groupValue: _selectedRole,
            activeColor: AppConstants.primaryColor,
            onChanged: (v) => setState(() => _selectedRole = v!),
          ),
          Text(label),
        ],
      ),
    );
  }

  Widget _buildRoleSpecificFields() {
    if (_selectedRole == 'student') return _buildStudentFields();
    if (_selectedRole == 'college') return _buildCollegeFields();
    return _buildCompanyFields();
  }

  Widget _buildStudentFields() {
    final currentYear = DateTime.now().year;
    final yearOptions = List.generate(15, (i) => (currentYear - i).toString());

    return Column(
      children: [
        TextFormField(controller: _studentNameController, decoration: _inputDecoration('الاسم الكامل'), validator: (v) => v!.isEmpty ? 'مطلوب' : null),
        const SizedBox(height: 16),
        TextFormField(controller: _nationalIdController, decoration: _inputDecoration('الرقم الوطني'), validator: (v) => v!.isEmpty ? 'مطلوب' : null),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedGender,
                items: const [DropdownMenuItem(value: 'ذكر', child: Text('ذكر')), DropdownMenuItem(value: 'أنثى', child: Text('أنثى'))],
                onChanged: (v) => setState(() => _selectedGender = v!),
                decoration: _inputDecoration('الجنس'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: InkWell(
              onTap: () async {
                final date = await showDatePicker(context: context, initialDate: DateTime(2002), firstDate: DateTime(1980), lastDate: DateTime.now());
                if (date != null) setState(() => _dateOfBirth = date);
              },
              child: InputDecorator(
                decoration: _inputDecoration('تاريخ الميلاد'),
                child: Text(_dateOfBirth == null ? '' : '${_dateOfBirth!.year}-${_dateOfBirth!.month}-${_dateOfBirth!.day}'),
              ),
            )),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(controller: _studentPhoneController, decoration: _inputDecoration('رقم الهاتف'), keyboardType: TextInputType.phone),
        const SizedBox(height: 16),
        TextFormField(controller: _studentAddressController, decoration: _inputDecoration('العنوان'), maxLines: 2),
        const SizedBox(height: 24),
        const Text('المعلومات الأكاديمية (اختياري)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 12),
        // University Dropdowns
        _buildAcademicSelectors(),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedEnrollmentYear,
          decoration: _inputDecoration('سنة الالتحاق'),
          items: yearOptions.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
          onChanged: (v) => setState(() => _selectedEnrollmentYear = v),
          hint: const Text('اختر السنة'),
        ),
      ],
    );
  }

  Widget _buildCollegeFields() {
    final currentYear = DateTime.now().year;
    final yearOptions = List.generate(currentYear - 1950 + 1, (i) => (currentYear - i).toString());

    return Column(
      children: [
        TextFormField(controller: _collegeNameController, decoration: _inputDecoration('اسم الكلية'), validator: (v) => v!.isEmpty ? 'مطلوب' : null),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedCollegeUniversity,
          decoration: _inputDecoration('الجامعة التابعة لها'),
          hint: const Text('اختر الجامعة'),
          items: _allUniversities.map((uni) => DropdownMenuItem(value: uni['اسم_الجامعة'] as String, child: Text(uni['اسم_الجامعة']))).toList(),
          onChanged: (v) => setState(() => _selectedCollegeUniversity = v),
        ),
        const SizedBox(height: 16),
        TextFormField(controller: _deanController, decoration: _inputDecoration('اسم العميد')),
        const SizedBox(height: 16),
        TextFormField(controller: _collegePhoneController, decoration: _inputDecoration('رقم الهاتف'), keyboardType: TextInputType.phone),
        const SizedBox(height: 16),
        TextFormField(controller: _collegeAddressController, decoration: _inputDecoration('العنوان'), maxLines: 2),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedCollegeEstYear,
          decoration: _inputDecoration('سنة التأسيس'),
          hint: const Text('اختر السنة'),
          items: yearOptions.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
          onChanged: (v) => setState(() => _selectedCollegeEstYear = v),
        ),
        const SizedBox(height: 24),
        const Text('إضافة التخصصات', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _majorInputController,
                decoration: _inputDecoration('اسم التخصص'),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () {
                if (_majorInputController.text.isNotEmpty) {
                  setState(() {
                    _collegeMajors.add(_majorInputController.text.trim());
                    _majorInputController.clear();
                  });
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor, foregroundColor: Colors.white),
              child: const Text('إضافة'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: _collegeMajors.map((major) => Chip(
            label: Text(major),
            onDeleted: () => setState(() => _collegeMajors.remove(major)),
          )).toList(),
        ),
      ],
    );
  }

  Widget _buildCompanyFields() {
    final currentYear = DateTime.now().year;
    final yearOptions = List.generate(currentYear - 1950 + 1, (i) => (currentYear - i).toString());

    return Column(
      children: [
        TextFormField(controller: _companyNameController, decoration: _inputDecoration('اسم الشركة'), validator: (v) => v!.isEmpty ? 'مطلوب' : null),
        const SizedBox(height: 16),
        TextFormField(controller: _companyTypeController, decoration: _inputDecoration('مجال الشركة (مثلاً: تقنية معلومات)')),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: TextFormField(controller: _crController, decoration: _inputDecoration('السجل التجاري'))),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: _taxController, decoration: _inputDecoration('الرقم الضريبي'))),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(controller: _companyPhoneController, decoration: _inputDecoration('رقم الهاتف'), keyboardType: TextInputType.phone),
        const SizedBox(height: 16),
        TextFormField(controller: _companyAddressController, decoration: _inputDecoration('العنوان الرئيسي')),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedCompanyEstYear,
                decoration: _inputDecoration('سنة التأسيس'),
                hint: const Text('سنة التأسيس'),
                items: yearOptions.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                onChanged: (v) => setState(() => _selectedCompanyEstYear = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: _employeesController, decoration: _inputDecoration('عدد الموظفين'), keyboardType: TextInputType.number)),
          ],
        ),
      ],
    );
  }

  Widget _buildAcademicSelectors() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          value: _selectedUniversityName,
          decoration: _inputDecoration('الجامعة'),
          hint: const Text('اختر الجامعة'),
          items: _allUniversities.map((uni) => DropdownMenuItem(value: uni['اسم_الجامعة'] as String, child: Text(uni['اسم_الجامعة']))).toList(),
          onChanged: (value) {
            setState(() {
              _selectedUniversityName = value;
              _selectedCollegeName = null;
              _selectedMajorName = null;
              _selectedYear = null;
              _years = [];
              final uniData = _allUniversities.firstWhere((u) => u['اسم_الجامعة'] == value);
              _colleges = uniData['الكليات'];
            });
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _selectedCollegeName,
          decoration: _inputDecoration('الكلية'),
          hint: const Text('اختر الكلية'),
          items: _colleges.map<DropdownMenuItem<String>>((c) => DropdownMenuItem(value: c['اسم_الكلية'], child: Text(c['اسم_الكلية']))).toList(),
          onChanged: (value) {
            setState(() {
              _selectedCollegeName = value;
              _selectedMajorName = null;
              _selectedYear = null;
              final collegeData = _colleges.firstWhere((c) => c['اسم_الكلية'] == value);
              _majors = collegeData['التخصصات'] ?? [];
            });
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _selectedMajorName,
          decoration: _inputDecoration('التخصص'),
          hint: const Text('اختر التخصص'),
          items: _majors.map<DropdownMenuItem<String>>((m) => DropdownMenuItem(value: m['اسم_التخصص'], child: Text(m['اسم_التخصص']))).toList(),
          onChanged: (value) {
            setState(() {
              _selectedMajorName = value;
              _selectedYear = null;
              final majorData = _majors.firstWhere((m) => m['اسم_التخصص'] == value);
              _years = List<String>.from(majorData['السنوات'] ?? []);
            });
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _selectedYear,
          decoration: _inputDecoration('المستوى الدراسي'),
          hint: const Text('اختر المستوى'),
          items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
          onChanged: (v) => setState(() => _selectedYear = v),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    _generatedOtp = (100000 + Random().nextInt(900000)).toString();
    setState(() => _isLoading = true);

    final emailSent = await _emailService.sendVerificationCode(_emailController.text.trim(), _generatedOtp!);
    setState(() => _isLoading = false);

    if (!emailSent) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل إرسال رمز التحقق')));
      return;
    }

    final verified = await _showVerificationDialog();
    if (!verified) return;

    setState(() => _isLoading = true);

    Map<String, dynamic> extraData = {};
    String fullName = '';

    if (_selectedRole == 'student') {
      fullName = _studentNameController.text.trim();
      int academicLevelInt = 1;
      if (_selectedYear != null) {
        final match = RegExp(r'\d+').firstMatch(_selectedYear!);
        if (match != null) academicLevelInt = int.parse(match.group(0)!);
      }
      extraData = {
        'national_id': _nationalIdController.text,
        'gender': _selectedGender,
        'date_of_birth': _dateOfBirth?.toIso8601String(),
        'phone': _studentPhoneController.text,
        'address': _studentAddressController.text,
        'university': _selectedUniversityName,
        'college': _selectedCollegeName,
        'major': _selectedMajorName,
        'academicLevel': academicLevelInt,
        'enrollment_year': int.tryParse(_selectedEnrollmentYear ?? ''),
      };
    } else if (_selectedRole == 'college') {
      fullName = _collegeNameController.text.trim();
      extraData = {
        'name': _collegeNameController.text,
        'university': _selectedCollegeUniversity,
        'dean': _deanController.text,
        'phone': _collegePhoneController.text,
        'address': _collegeAddressController.text,
        'established_year': int.tryParse(_selectedCollegeEstYear ?? ''),
        'majors': _collegeMajors.join(','),
      };
    } else if (_selectedRole == 'company') {
      fullName = _companyNameController.text.trim();
      extraData = {
        'name': _companyNameController.text,
        'type': _companyTypeController.text,
        'commercial_register': _crController.text,
        'tax_number': _taxController.text,
        'phone': _companyPhoneController.text,
        'address': _companyAddressController.text,
        'established_year': int.tryParse(_selectedCompanyEstYear ?? ''),
        'employees_count': int.tryParse(_employeesController.text),
      };
    }

    final success = await _authService.register(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      fullName: fullName,
      role: _selectedRole,
      extraData: extraData,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إنشاء الحساب بنجاح!')));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حدث خطأ أثناء إنشاء الحساب')));
      }
    }
  }

  Future<bool> _showVerificationDialog() async {
    final otpController = TextEditingController();
    String? errorText;
    return await showDialog<bool>(
      barrierDismissible: false,
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('التحقق من البريد الإلكتروني'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('تم إرسال رمز التحقق إلى ${_emailController.text}'),
              const SizedBox(height: 16),
              TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(labelText: 'رمز التحقق', border: const OutlineInputBorder(), errorText: errorText),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                if (otpController.text == _generatedOtp) Navigator.pop(context, true);
                else setDialogState(() => errorText = 'رمز التحقق غير صحيح');
              },
              child: const Text('تحقق'),
            ),
          ],
        ),
      ),
    ) ?? false;
  }
}
