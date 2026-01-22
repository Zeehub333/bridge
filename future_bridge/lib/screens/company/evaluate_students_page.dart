import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class EvaluateStudentsPage extends StatefulWidget {
  final int companyId;

  const EvaluateStudentsPage({super.key, required this.companyId});

  @override
  State<EvaluateStudentsPage> createState() => _EvaluateStudentsPageState();
}

class _EvaluateStudentsPageState extends State<EvaluateStudentsPage> {
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _evaluations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final conn = await DatabaseHelper.getConnection();
      
      // Get students who applied to this company's jobs
      final studentsResult = await conn.execute('''
        SELECT DISTINCT u.id, u.full_name, u.email, s.major, s.academic_level
        FROM job_applications ja
        JOIN jobs j ON ja.job_id = j.id
        JOIN users u ON ja.student_id = u.id
        LEFT JOIN students s ON u.id = s.user_id
        WHERE j.company_id = ${widget.companyId}
        ORDER BY u.full_name
      ''');
      _students = studentsResult.map((row) => row.toColumnMap()).toList();
      
      // Get existing evaluations
      final evalResult = await conn.execute('''
        SELECT * FROM student_evaluations
        WHERE company_id = ${widget.companyId}
      ''');
      _evaluations = evalResult.map((row) => row.toColumnMap()).toList();
      
      await conn.close();
    } catch (e) {
      debugPrint('Error loading data: $e');
    }
    setState(() => _isLoading = false);
  }

  int? _getStudentRating(int studentId) {
    final eval = _evaluations.firstWhere(
      (e) => e['student_id'] == studentId,
      orElse: () => {},
    );
    return eval['rating'] as int?;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقييم الطلاب'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _students.isEmpty
              ? _buildEmptyState()
              : _buildStudentsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'لا يوجد طلاب متقدمين',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'سيظهر الطلاب المتقدمين لوظائفكم هنا',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentsList() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _students.length,
        itemBuilder: (context, index) {
          final student = _students[index];
          return _buildStudentCard(student);
        },
      ),
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> student) {
    final rating = _getStudentRating(student['id']);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppConstants.primaryColor,
                  child: Text(
                    (student['full_name'] ?? 'S')[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student['full_name'] ?? '-',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        student['major'] ?? 'تخصص غير محدد',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('التقييم:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (i) => IconButton(
                onPressed: () => _rateStudent(student['id'], i + 1),
                icon: Icon(
                  rating != null && i < rating ? Icons.star : Icons.star_border,
                  color: rating != null && i < rating ? Colors.amber : Colors.grey,
                  size: 28,
                ),
              )),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rateStudent(int studentId, int rating) async {
    try {
      final conn = await DatabaseHelper.getConnection();
      
      // Check if evaluation exists
      final existing = await conn.execute('''
        SELECT id FROM student_evaluations 
        WHERE company_id = ${widget.companyId} AND student_id = $studentId
      ''');
      
      if (existing.isNotEmpty) {
        await conn.execute('''
          UPDATE student_evaluations SET rating = $rating, updated_at = NOW()
          WHERE company_id = ${widget.companyId} AND student_id = $studentId
        ''');
      } else {
        await conn.execute('''
          INSERT INTO student_evaluations (company_id, student_id, rating)
          VALUES (${widget.companyId}, $studentId, $rating)
        ''');
      }
      
      await conn.close();
      _loadData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ التقييم'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint('Error rating student: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
