import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class CollegeReportsPage extends StatefulWidget {
  final int collegeId;
  final String collegeName;

  const CollegeReportsPage({super.key, required this.collegeId, required this.collegeName});

  @override
  State<CollegeReportsPage> createState() => _CollegeReportsPageState();
}

class _CollegeReportsPageState extends State<CollegeReportsPage> {
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _topSkills = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() => _isLoading = true);
    try {
      final conn = await DatabaseHelper.getConnection();
      
      // Student stats
      var result = await conn.execute("SELECT COUNT(*) as count FROM students WHERE college_name = \$1", parameters: [widget.collegeName]);
      _stats['total_students'] = result.first.toColumnMap()['count'] ?? 0;
      
      result = await conn.execute("SELECT COUNT(*) as count FROM students WHERE college_name = \$1 AND status = 'approved'", parameters: [widget.collegeName]);
      _stats['approved_students'] = result.first.toColumnMap()['count'] ?? 0;
      
      // Courses
      result = await conn.execute("SELECT COUNT(*) as count FROM courses WHERE college_id = ${widget.collegeId}");
      _stats['total_courses'] = result.first.toColumnMap()['count'] ?? 0;
      
      // Learning outcomes
      result = await conn.execute("SELECT COUNT(*) as count FROM learning_outcomes WHERE college_id = ${widget.collegeId}");
      _stats['total_outcomes'] = result.first.toColumnMap()['count'] ?? 0;
      
      // Students who applied to jobs
      result = await conn.execute('''
        SELECT COUNT(DISTINCT ja.student_id) as count
        FROM job_applications ja
        JOIN students s ON ja.student_id = s.user_id
        WHERE s.college_name = \$1
      ''', parameters: [widget.collegeName]);
      _stats['students_applied'] = result.first.toColumnMap()['count'] ?? 0;
      
      // Top demanded skills
      result = await conn.execute('''
        SELECT sk.name, COUNT(*) as demand
        FROM jobs j
        CROSS JOIN skills sk
        WHERE j.description ILIKE '%' || sk.name || '%'
        GROUP BY sk.name ORDER BY demand DESC LIMIT 5
      ''');
      _topSkills = result.map((row) => row.toColumnMap()).toList();
      
      await conn.close();
    } catch (e) {
      debugPrint('Error loading reports: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير والإحصائيات'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadReports,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildJobMarketSection(),
                    const SizedBox(height: 24),
                    _buildTopSkillsSection(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard('إجمالي الطلاب', _stats['total_students'] ?? 0, Icons.people, Colors.blue),
        _buildStatCard('طلاب معتمدين', _stats['approved_students'] ?? 0, Icons.check_circle, Colors.green),
        _buildStatCard('المقررات', _stats['total_courses'] ?? 0, Icons.book, Colors.purple),
        _buildStatCard('مخرجات التعلم', _stats['total_outcomes'] ?? 0, Icons.school, Colors.orange),
      ],
    );
  }

  Widget _buildStatCard(String title, int value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Text('$value', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildJobMarketSection() {
    final total = _stats['total_students'] ?? 0;
    final applied = _stats['students_applied'] ?? 0;
    final percentage = total > 0 ? (applied / total * 100) : 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('مشاركة الطلاب في سوق العمل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            Center(
              child: Text('$applied', style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
            ),
            Center(child: Text('طالب تقدموا للفرص', style: TextStyle(color: Colors.grey[600]))),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: percentage / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation(AppConstants.primaryColor),
              minHeight: 10,
              borderRadius: BorderRadius.circular(5),
            ),
            const SizedBox(height: 8),
            Center(child: Text('${percentage.toStringAsFixed(1)}% من الطلاب', style: TextStyle(color: Colors.grey[500]))),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSkillsSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('المهارات الأكثر طلباً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            if (_topSkills.isEmpty)
              Center(child: Text('لا توجد بيانات', style: TextStyle(color: Colors.grey[500])))
            else
              ..._topSkills.asMap().entries.map((entry) {
                final index = entry.key;
                final skill = entry.value;
                final maxDemand = (_topSkills.first['demand'] as int?) ?? 1;
                final demand = (skill['demand'] as int?) ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: AppConstants.primaryColor,
                        child: Text('${index + 1}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(skill['name'] ?? '-'),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: demand / maxDemand,
                              backgroundColor: Colors.grey[200],
                              valueColor: AlwaysStoppedAnimation(AppConstants.primaryColor),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('$demand', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
