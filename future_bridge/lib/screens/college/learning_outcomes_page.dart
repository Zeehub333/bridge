import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class LearningOutcomesPage extends StatefulWidget {
  final int collegeId;

  const LearningOutcomesPage({super.key, required this.collegeId});

  @override
  State<LearningOutcomesPage> createState() => _LearningOutcomesPageState();
}

class _LearningOutcomesPageState extends State<LearningOutcomesPage> {
  List<Map<String, dynamic>> _courses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() => _isLoading = true);
    try {
      final conn = await DatabaseHelper.getConnection();
      final result = await conn.execute('''
        SELECT * FROM courses 
        WHERE college_id = ${widget.collegeId}
        ORDER BY level, code
      ''');
      _courses = result.map((row) => row.toColumnMap()).toList();
      await conn.close();
    } catch (e) {
      debugPrint('Error loading courses: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مخرجات التعلم'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _courses.isEmpty
              ? _buildEmptyState()
              : _buildCoursesList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'لا توجد مقررات',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'أضف مقررات لعرض مخرجات التعلم',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildCoursesList() {
    return RefreshIndicator(
      onRefresh: _loadCourses,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _courses.length,
        itemBuilder: (context, index) {
          final course = _courses[index];
          return _buildCourseCard(course);
        },
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> course) {
    final skills = (course['skills_covered'] ?? '').toString();
    final skillsList = skills.isNotEmpty ? skills.split(',').map((s) => s.trim()).toList() : <String>[];
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
          child: Text(
            '${course['level'] ?? '-'}',
            style: TextStyle(
              color: AppConstants.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          course['title'] ?? '',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(course['code'] ?? ''),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (course['description'] != null && course['description'].toString().isNotEmpty) ...[
                  const Text(
                    'وصف المقرر:',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(course['description']),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'المهارات المكتسبة:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                if (skillsList.isEmpty)
                  Text('لم يتم تحديد مهارات', style: TextStyle(color: Colors.grey[500]))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: skillsList.map((skill) => Chip(
                      label: Text(skill),
                      backgroundColor: AppConstants.secondaryColor.withOpacity(0.3),
                      labelStyle: const TextStyle(fontSize: 12),
                    )).toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
