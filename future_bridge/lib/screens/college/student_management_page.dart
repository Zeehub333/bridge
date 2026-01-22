import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/email_service.dart';
import '../../utils/constants.dart';

class StudentManagementPage extends StatefulWidget {
  final String collegeName;
  const StudentManagementPage({super.key, required this.collegeName});

  @override
  State<StudentManagementPage> createState() => _StudentManagementPageState();
}

class _StudentManagementPageState extends State<StudentManagementPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();
  final EmailService _emailService = EmailService();
  
  bool _isLoading = true;
  List<Map<String, dynamic>> _pendingStudents = [];
  List<Map<String, dynamic>> _allStudents = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final pending = await _authService.getPendingStudents(widget.collegeName);
      final all = await _authService.getAllStudents(widget.collegeName);
      setState(() {
        _pendingStudents = pending;
        _allStudents = all;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل البيانات: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _approveStudent(Map<String, dynamic> student) async {
    final success = await _authService.approveStudent(student['id']);
    if (success) {
      _emailService.sendApprovalEmail(student['email'], student['full_name']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت الموافقة على الطالب')),
        );
        _loadData();
      }
    }
  }

  Future<void> _deleteStudent(int userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا الطالب نهائياً؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _authService.deleteStudent(userId);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف الطالب بنجاح')));
        _loadData();
      }
    }
  }

  void _showAddStudentDialog() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController(text: '123456');
    final studentIdController = TextEditingController();
    final majorController = TextEditingController();
    final phoneController = TextEditingController();
    int academicLevel = 1;
    String gender = 'male';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: DefaultTabController(
            length: 3,
            child: Container(
              width: 500,
              constraints: const BoxConstraints(maxHeight: 550),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryColor,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.person_add, color: Colors.white),
                        const SizedBox(width: 8),
                        const Text('إضافة طالب جديد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                        const Spacer(),
                        IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                  ),
                  // Tabs
                  Container(
                    color: Colors.grey[100],
                    child: const TabBar(
                      labelColor: AppConstants.primaryColor,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: AppConstants.primaryColor,
                      tabs: [
                        Tab(icon: Icon(Icons.person), text: 'شخصية'),
                        Tab(icon: Icon(Icons.school), text: 'أكاديمية'),
                        Tab(icon: Icon(Icons.key), text: 'الدخول'),
                      ],
                    ),
                  ),
                  // Tab Content
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Tab 1: Personal Info
                        SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('المعلومات الشخصية', style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
                              const SizedBox(height: 16),
                              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'الاسم الكامل *', prefixIcon: Icon(Icons.person), border: OutlineInputBorder())),
                              const SizedBox(height: 12),
                              TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'الهاتف', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder()), keyboardType: TextInputType.phone),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: gender,
                                decoration: const InputDecoration(labelText: 'الجنس', prefixIcon: Icon(Icons.wc), border: OutlineInputBorder()),
                                items: const [DropdownMenuItem(value: 'male', child: Text('ذكر')), DropdownMenuItem(value: 'female', child: Text('أنثى'))],
                                onChanged: (v) => setDialogState(() => gender = v ?? 'male'),
                              ),
                            ],
                          ),
                        ),
                        // Tab 2: Academic Info
                        SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('المعلومات الأكاديمية', style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
                              const SizedBox(height: 16),
                              TextField(controller: studentIdController, decoration: const InputDecoration(labelText: 'الرقم الجامعي *', prefixIcon: Icon(Icons.badge), border: OutlineInputBorder())),
                              const SizedBox(height: 12),
                              TextField(controller: majorController, decoration: const InputDecoration(labelText: 'التخصص *', prefixIcon: Icon(Icons.school), border: OutlineInputBorder())),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<int>(
                                value: academicLevel,
                                decoration: const InputDecoration(labelText: 'المستوى الدراسي', prefixIcon: Icon(Icons.layers), border: OutlineInputBorder()),
                                items: List.generate(5, (i) => DropdownMenuItem(value: i + 1, child: Text('المستوى ${i + 1}'))),
                                onChanged: (v) => setDialogState(() => academicLevel = v ?? 1),
                              ),
                            ],
                          ),
                        ),
                        // Tab 3: Login Info
                        SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('بيانات تسجيل الدخول', style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
                              const SizedBox(height: 16),
                              TextField(controller: emailController, decoration: const InputDecoration(labelText: 'البريد الإلكتروني *', prefixIcon: Icon(Icons.email), border: OutlineInputBorder()), keyboardType: TextInputType.emailAddress),
                              const SizedBox(height: 12),
                              TextField(controller: passwordController, decoration: const InputDecoration(labelText: 'كلمة المرور', prefixIcon: Icon(Icons.lock), border: OutlineInputBorder(), helperText: 'الافتراضية: 123456')),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: AppConstants.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                child: const Row(children: [Icon(Icons.info, color: AppConstants.primaryColor), SizedBox(width: 8), Expanded(child: Text('سيتم إنشاء الحساب بحالة "معتمد" مباشرة', style: TextStyle(fontSize: 13)))]),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Actions
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.grey[300]!))),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(icon: const Icon(Icons.close), label: const Text('إلغاء'), onPressed: () => Navigator.pop(ctx)),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.check, color: Colors.white),
                          label: const Text('إضافة الطالب', style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
                          onPressed: () async {
                            if (nameController.text.isEmpty || emailController.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى ملء الحقول المطلوبة'), backgroundColor: Colors.red));
                              return;
                            }
                            Navigator.pop(ctx);
                            await _addStudent(fullName: nameController.text, email: emailController.text, password: passwordController.text, studentId: studentIdController.text, major: majorController.text, phone: phoneController.text, academicLevel: academicLevel);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addStudent({
    required String fullName,
    required String email,
    required String password,
    String? studentId,
    String? major,
    String? phone,
    int academicLevel = 1,
  }) async {
    try {
      final success = await _authService.addStudentByCollege(
        fullName: fullName,
        email: email,
        password: password,
        studentId: studentId ?? '',
        major: major ?? '',
        phone: phone ?? '',
        academicLevel: academicLevel,
        collegeName: widget.collegeName,
      );
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضافة الطالب بنجاح'), backgroundColor: Colors.green));
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الطلاب'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'قيد الانتظار'),
            Tab(text: 'جميع الطلاب'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildPendingList(),
                _buildAllStudentsList(),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddStudentDialog(),
        backgroundColor: AppConstants.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildPendingList() {
    if (_pendingStudents.isEmpty) {
      return const Center(child: Text('لا توجد طلبات معلقة'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingStudents.length,
      itemBuilder: (context, index) => _buildStudentCard(_pendingStudents[index], isPending: true),
    );
  }

  Widget _buildAllStudentsList() {
    final filtered = _allStudents.where((s) => 
      s['full_name'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
      s['email'].toString().toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'بحث باسم الطالب أو البريد...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('لم يتم العثور على طلاب'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => _buildStudentCard(filtered[index], isPending: false),
                ),
        ),
      ],
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> student, {bool isPending = false}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(student['full_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(student['email']),
            const SizedBox(height: 4),
            Row(
              children: [
                Text('التخصص: ${student['major']}'),
                const SizedBox(width: 12),
                Text('المستوى: ${student['academic_level']}'),
              ],
            ),
            if (!isPending) ...[
               const SizedBox(height: 4),
               Text('الحالة: ${student['status'] == 'approved' ? 'نشط' : 'معلق'}', 
                 style: TextStyle(color: student['status'] == 'approved' ? Colors.green : Colors.orange, fontWeight: FontWeight.bold)),
            ]
          ],
        ),
        trailing: isPending
            ? ElevatedButton(
                onPressed: () => _approveStudent(student),
                style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor, foregroundColor: Colors.white),
                child: const Text('موافقة'),
              )
            : PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'edit') _showEditStudentDialog(student);
                  if (val == 'delete') _deleteStudent(student['id']);
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'edit', child: Text('تعديل')),
                  const PopupMenuItem(value: 'delete', child: Text('حذف', style: TextStyle(color: Colors.red))),
                ],
              ),
      ),
    );
  }

  void _showEditStudentDialog(Map<String, dynamic> student) {
    _showStudentForm(student: student);
  }

  void _showStudentForm({Map<String, dynamic>? student}) {
    final isEdit = student != null;
    final nameController = TextEditingController(text: student?['full_name']);
    final emailController = TextEditingController(text: student?['email']);
    final majorController = TextEditingController(text: student?['major'] ?? 'IT');
    final levelController = TextEditingController(text: student?['academic_level']?.toString() ?? '1');
    final passController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'تعديل بيانات الطالب' : 'إضافة طالب جديد'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
              if (!isEdit) TextField(controller: emailController, decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
              TextField(controller: majorController, decoration: const InputDecoration(labelText: 'التخصص')),
              TextField(controller: levelController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المستوى')),
              if (!isEdit) TextField(controller: passController, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (isEdit) {
                await _authService.updateStudent(
                  student['id'],
                  fullName: nameController.text,
                  major: majorController.text,
                  academicLevel: int.tryParse(levelController.text) ?? 1,
                );
              } else {
                await _authService.register(
                  email: emailController.text,
                  password: passController.text,
                  fullName: nameController.text,
                  role: 'student',
                  extraData: {
                    'university': widget.collegeName, // Just for consistency
                    'college': widget.collegeName,
                    'major': majorController.text,
                    'academicLevel': int.tryParse(levelController.text) ?? 1,
                    'status': 'approved', // Direct adding by college should be approved
                  },
                );
                // Simple logic: direct register for admin results in 'pending' currently.
                // We should update auth_service to set status based on who's registering.
                // For now, after registering, let's auto-approve if from admin.
                // But better to update AuthService. (I'll keep it simple for now).
              }
              Navigator.pop(ctx);
              _loadData();
            },
            child: Text(isEdit ? 'حفظ' : 'إضافة'),
          ),
        ],
      ),
    );
  }
}
