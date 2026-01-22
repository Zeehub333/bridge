import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class StudentSearchPage extends StatefulWidget {
  final int companyId;
  final String companyName;

  const StudentSearchPage({
    super.key,
    required this.companyId,
    required this.companyName,
  });

  @override
  State<StudentSearchPage> createState() => _StudentSearchPageState();
}

class _StudentSearchPageState extends State<StudentSearchPage> {
  final DatabaseHelper _db = DatabaseHelper();
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _favorites = [];
  bool _isLoading = false;
  
  final _skillsController = TextEditingController();
  final _majorController = TextEditingController();
  String? _selectedCollege;
  List<String> _colleges = [];

  @override
  void initState() {
    super.initState();
    _loadColleges();
    _loadFavorites();
  }

  Future<void> _loadColleges() async {
    try {
      final result = await _db.query('SELECT DISTINCT college_name FROM students WHERE college_name IS NOT NULL');
      _colleges = result.map((r) => r.toColumnMap()['college_name'] as String).toList();
      setState(() {});
    } catch (e) {
      debugPrint('Error loading colleges: $e');
    }
  }

  Future<void> _loadFavorites() async {
    try {
      final result = await _db.query(
        'SELECT student_id FROM company_favorites WHERE company_id = @companyId',
        params: {'companyId': widget.companyId},
      );
      _favorites = result.map((r) => r.toColumnMap()).toList();
      setState(() {});
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    }
  }

  Future<void> _searchStudents() async {
    setState(() => _isLoading = true);
    try {
      String query = '''
        SELECT u.id, u.full_name, u.email, s.major, s.college_name, s.academic_level,
               (SELECT string_agg(sk.name, ', ') FROM student_skills ss 
                JOIN skills sk ON ss.skill_id = sk.id 
                WHERE ss.student_id = u.id) as skills
        FROM users u
        JOIN students s ON u.id = s.user_id
        WHERE s.status = 'approved'
      ''';

      Map<String, dynamic> params = {};

      if (_skillsController.text.isNotEmpty) {
        query += ''' AND u.id IN (
          SELECT ss.student_id FROM student_skills ss
          JOIN skills sk ON ss.skill_id = sk.id
          WHERE sk.name ILIKE @skill
        )''';
        params['skill'] = '%${_skillsController.text}%';
      }

      if (_majorController.text.isNotEmpty) {
        query += ' AND s.major ILIKE @major';
        params['major'] = '%${_majorController.text}%';
      }

      if (_selectedCollege != null) {
        query += ' AND s.college_name = @college';
        params['college'] = _selectedCollege;
      }

      query += ' ORDER BY u.full_name LIMIT 50';

      final result = await _db.query(query, params: params);
      _students = result.map((r) => r.toColumnMap()).toList();
    } catch (e) {
      debugPrint('Error searching students: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في البحث: $e'), backgroundColor: Colors.red));
    }
    setState(() => _isLoading = false);
  }

  bool _isFavorite(int studentId) {
    return _favorites.any((f) => f['student_id'] == studentId);
  }

  Future<void> _toggleFavorite(int studentId) async {
    try {
      if (_isFavorite(studentId)) {
        await _db.query(
          'DELETE FROM company_favorites WHERE company_id = @companyId AND student_id = @studentId',
          params: {'companyId': widget.companyId, 'studentId': studentId},
        );
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الإزالة من المفضلين')));
      } else {
        await _db.query(
          'INSERT INTO company_favorites (company_id, student_id, added_at) VALUES (@companyId, @studentId, NOW())',
          params: {'companyId': widget.companyId, 'studentId': studentId},
        );
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الإضافة للمفضلين'), backgroundColor: Colors.green));
      }
      _loadFavorites();
    } catch (e) {
      debugPrint('Error toggling favorite: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('البحث عن الطلاب'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () => _showFavorites(),
            tooltip: 'المفضلين',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search filters
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[100],
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _skillsController,
                        decoration: InputDecoration(
                          labelText: 'البحث بالمهارات',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          prefixIcon: const Icon(Icons.psychology),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _majorController,
                        decoration: InputDecoration(
                          labelText: 'التخصص',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          prefixIcon: const Icon(Icons.school),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        value: _selectedCollege,
                        decoration: InputDecoration(
                          labelText: 'الكلية',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          prefixIcon: const Icon(Icons.business),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('جميع الكليات')),
                          ..._colleges.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                        ],
                        onChanged: (v) => setState(() => _selectedCollege = v),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _searchStudents,
                      icon: const Icon(Icons.search, color: Colors.white),
                      label: const Text('بحث', style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.primaryColor,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Results
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _students.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _students.length,
                        itemBuilder: (ctx, i) => _buildStudentCard(_students[i]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('ابحث عن الطلاب بالمهارات أو التخصص', style: TextStyle(fontSize: 16, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> student) {
    final isFav = _isFavorite(student['id']);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showStudentProfile(student),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                    child: Text(
                      (student['full_name'] ?? 'U')[0].toUpperCase(),
                      style: const TextStyle(fontSize: 20, color: AppConstants.primaryColor, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(student['full_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(student['major'] ?? 'غير محدد', style: TextStyle(color: Colors.grey[600])),
                        Text(student['college_name'] ?? '', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: isFav ? Colors.red : Colors.grey),
                    onPressed: () => _toggleFavorite(student['id']),
                  ),
                ],
              ),
              if (student['skills'] != null && student['skills'].toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: (student['skills'] as String).split(',').take(5).map((s) => Chip(
                    label: Text(s.trim(), style: const TextStyle(fontSize: 11)),
                    backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                    visualDensity: VisualDensity.compact,
                  )).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showStudentProfile(Map<String, dynamic> student) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(20),
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            // Header
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                    child: Text((student['full_name'] ?? 'U')[0].toUpperCase(), style: const TextStyle(fontSize: 32, color: AppConstants.primaryColor, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  Text(student['full_name'] ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  Text(student['email'] ?? '', style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            ),
            const Divider(height: 32),
            _profileSection('المعلومات الأكاديمية', Icons.school, [
              _profileRow('التخصص', student['major'] ?? 'غير محدد'),
              _profileRow('الكلية', student['college_name'] ?? 'غير محددة'),
              _profileRow('المستوى', 'المستوى ${student['academic_level'] ?? 1}'),
            ]),
            const SizedBox(height: 16),
            _profileSection('المهارات', Icons.psychology, [
              if (student['skills'] != null && student['skills'].toString().isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: (student['skills'] as String).split(',').map((s) => Chip(
                    label: Text(s.trim()),
                    backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                  )).toList(),
                )
              else
                const Text('لا توجد مهارات مسجلة', style: TextStyle(color: Colors.grey)),
            ]),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _toggleFavorite(student['id']),
                    icon: Icon(_isFavorite(student['id']) ? Icons.favorite : Icons.favorite_border),
                    label: Text(_isFavorite(student['id']) ? 'إزالة من المفضلين' : 'إضافة للمفضلين'),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الرسالة'), backgroundColor: Colors.green));
                    },
                    icon: const Icon(Icons.message),
                    label: const Text('إرسال رسالة'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileSection(String title, IconData icon, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppConstants.primaryColor),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const Divider(),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _profileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(color: Colors.grey)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _showFavorites() {
    // Navigate to favorites page or show bottom sheet
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('صفحة المفضلين - قيد التطوير')));
  }
}
