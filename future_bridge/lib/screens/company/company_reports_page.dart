import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class CompanyReportsPage extends StatefulWidget {
  final int companyId;

  const CompanyReportsPage({super.key, required this.companyId});

  @override
  State<CompanyReportsPage> createState() => _CompanyReportsPageState();
}

class _CompanyReportsPageState extends State<CompanyReportsPage> {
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
      
      // Total jobs
      var result = await conn.execute('''
        SELECT COUNT(*) as count FROM jobs WHERE company_id = ${widget.companyId}
      ''');
      _stats['total_jobs'] = result.first.toColumnMap()['count'] ?? 0;
      
      // Total applications
      result = await conn.execute('''
        SELECT COUNT(*) as count FROM job_applications ja
        JOIN jobs j ON ja.job_id = j.id
        WHERE j.company_id = ${widget.companyId}
      ''');
      _stats['total_applications'] = result.first.toColumnMap()['count'] ?? 0;
      
      // Accepted applications
      result = await conn.execute('''
        SELECT COUNT(*) as count FROM job_applications ja
        JOIN jobs j ON ja.job_id = j.id
        WHERE j.company_id = ${widget.companyId} AND ja.status = 'accepted'
      ''');
      _stats['accepted'] = result.first.toColumnMap()['count'] ?? 0;
      
      // Rejected applications
      result = await conn.execute('''
        SELECT COUNT(*) as count FROM job_applications ja
        JOIN jobs j ON ja.job_id = j.id
        WHERE j.company_id = ${widget.companyId} AND ja.status = 'rejected'
      ''');
      _stats['rejected'] = result.first.toColumnMap()['count'] ?? 0;
      
      // Top skills from applicants
      result = await conn.execute('''
        SELECT sk.name, COUNT(*) as count
        FROM job_applications ja
        JOIN jobs j ON ja.job_id = j.id
        JOIN student_skills ss ON ja.student_id = ss.student_id
        JOIN skills sk ON ss.skill_id = sk.id
        WHERE j.company_id = ${widget.companyId}
        GROUP BY sk.name
        ORDER BY count DESC
        LIMIT 5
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
                    _buildTopSkillsSection(),
                    const SizedBox(height: 24),
                    _buildApplicationsChart(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatsGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'نظرة عامة',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildStatCard('إجمالي الوظائف', _stats['total_jobs'] ?? 0, Icons.work, Colors.blue),
            _buildStatCard('إجمالي الطلبات', _stats['total_applications'] ?? 0, Icons.description, Colors.orange),
            _buildStatCard('طلبات مقبولة', _stats['accepted'] ?? 0, Icons.check_circle, Colors.green),
            _buildStatCard('طلبات مرفوضة', _stats['rejected'] ?? 0, Icons.cancel, Colors.red),
          ],
        ),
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
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSkillsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'أكثر المهارات شيوعاً لدى المتقدمين',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        if (_topSkills.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'لا توجد بيانات كافية',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            ),
          )
        else
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: _topSkills.asMap().entries.map((entry) {
                  final index = entry.key;
                  final skill = entry.value;
                  final maxCount = (_topSkills.first['count'] as int?) ?? 1;
                  final count = (skill['count'] as int?) ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AppConstants.primaryColor,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(skill['name'] ?? '-'),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: count / maxCount,
                                backgroundColor: Colors.grey[200],
                                valueColor: AlwaysStoppedAnimation(AppConstants.primaryColor),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('$count', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildApplicationsChart() {
    final total = (_stats['total_applications'] as int?) ?? 0;
    final accepted = (_stats['accepted'] as int?) ?? 0;
    final rejected = (_stats['rejected'] as int?) ?? 0;
    final pending = total - accepted - rejected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'حالة الطلبات',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildStatusRow('قيد المراجعة', pending, Colors.orange, total),
                const SizedBox(height: 12),
                _buildStatusRow('مقبول', accepted, Colors.green, total),
                const SizedBox(height: 12),
                _buildStatusRow('مرفوض', rejected, Colors.red, total),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow(String label, int count, Color color, int total) {
    final percentage = total > 0 ? count / total : 0.0;
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 80, child: Text(label)),
        Expanded(
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 60,
          child: Text(
            '$count (${(percentage * 100).toStringAsFixed(0)}%)',
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}
