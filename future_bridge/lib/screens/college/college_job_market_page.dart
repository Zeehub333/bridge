import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class CollegeJobMarketPage extends StatefulWidget {
  final int collegeId;

  const CollegeJobMarketPage({super.key, required this.collegeId});

  @override
  State<CollegeJobMarketPage> createState() => _CollegeJobMarketPageState();
}

class _CollegeJobMarketPageState extends State<CollegeJobMarketPage> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _jobs = [];
  List<Map<String, dynamic>> _partners = [];
  bool _isLoading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final conn = await DatabaseHelper.getConnection();
      
      // Load jobs
      final jobsResult = await conn.execute('''
        SELECT j.*, c.company_name,
               (SELECT COUNT(*) FROM job_applications WHERE job_id = j.id) as applicants_count
        FROM jobs j
        LEFT JOIN companies c ON j.company_id = c.user_id
        ORDER BY j.created_at DESC
      ''');
      _jobs = jobsResult.map((row) => row.toColumnMap()).toList();
      
      // Load partner companies
      final partnersResult = await conn.execute('''
        SELECT DISTINCT c.company_name, c.company_type, u.email
        FROM companies c
        JOIN users u ON c.user_id = u.id
        JOIN jobs j ON j.company_id = c.user_id
      ''');
      _partners = partnersResult.map((row) => row.toColumnMap()).toList();
      
      await conn.close();
    } catch (e) {
      debugPrint('Error loading data: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سوق العمل'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'الفرص (${_jobs.length})'),
            Tab(text: 'الشركات (${_partners.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [_buildJobsList(), _buildPartnersList()],
            ),
    );
  }

  Widget _buildJobsList() {
    if (_jobs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.work_off, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('لا توجد فرص حالياً', style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _jobs.length,
        itemBuilder: (context, index) {
          final job = _jobs[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(job['title'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('${job['applicants_count'] ?? 0} متقدم', style: TextStyle(color: AppConstants.primaryColor, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(job['company_name'] ?? '-', style: TextStyle(color: Colors.grey[600])),
                  const SizedBox(height: 4),
                  Text(job['required_major'] ?? 'جميع التخصصات', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPartnersList() {
    if (_partners.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.handshake, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('لا توجد شركات متعاونة', style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _partners.length,
        itemBuilder: (context, index) {
          final partner = _partners[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.indigo.withOpacity(0.1),
                child: const Icon(Icons.business, color: Colors.indigo),
              ),
              title: Text(partner['company_name'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(partner['company_type'] ?? '-'),
              trailing: const Icon(Icons.chevron_left, color: Colors.grey),
            ),
          );
        },
      ),
    );
  }
}
