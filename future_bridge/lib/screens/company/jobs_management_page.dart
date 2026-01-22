import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class JobsManagementPage extends StatefulWidget {
  final int companyId;
  final String companyName;

  const JobsManagementPage({
    super.key,
    required this.companyId,
    required this.companyName,
  });

  @override
  State<JobsManagementPage> createState() => _JobsManagementPageState();
}

class _JobsManagementPageState extends State<JobsManagementPage> with SingleTickerProviderStateMixin {
  final DatabaseHelper _db = DatabaseHelper();
  List<Map<String, dynamic>> _jobs = [];
  bool _isLoading = true;
  late TabController _tabController;
  String _filter = 'all';

  // Stats
  int _totalJobs = 0;
  int _activeJobs = 0;
  int _closedJobs = 0;
  int _totalApplicants = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final jobs = await _db.query(
        'SELECT * FROM job_opportunities WHERE company_id = @companyId ORDER BY created_at DESC',
        params: {'companyId': widget.companyId},
      );
      
      _jobs = jobs.map((r) => r.toColumnMap()).toList();
      _totalJobs = _jobs.length;
      _activeJobs = _jobs.where((j) => j['status'] == 'active' || j['status'] == 'مفتوحة').length;
      _closedJobs = _jobs.where((j) => j['status'] == 'closed' || j['status'] == 'مغلقة').length;
      
      // Count applicants
      final applicants = await _db.query(
        'SELECT COUNT(*) as count FROM job_applications WHERE opportunity_id IN (SELECT id FROM job_opportunities WHERE company_id = @companyId)',
        params: {'companyId': widget.companyId},
      );
      if (applicants.isNotEmpty) {
        _totalApplicants = applicants.first.toColumnMap()['count'] ?? 0;
      }
    } catch (e) {
      debugPrint('Error loading jobs: $e');
    }
    setState(() => _isLoading = false);
  }

  List<Map<String, dynamic>> get _filteredJobs {
    if (_filter == 'all') return _jobs;
    if (_filter == 'active') return _jobs.where((j) => j['status'] == 'active' || j['status'] == 'مفتوحة').toList();
    if (_filter == 'closed') return _jobs.where((j) => j['status'] == 'closed' || j['status'] == 'مغلقة').toList();
    return _jobs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الفرص الوظيفية'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: AppConstants.secondaryColor,
          tabs: const [
            Tab(icon: Icon(Icons.work), text: 'الفرص'),
            Tab(icon: Icon(Icons.people), text: 'المتقدمين'),
            Tab(icon: Icon(Icons.bar_chart), text: 'الإحصائيات'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddJobDialog,
        backgroundColor: AppConstants.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('إضافة فرصة', style: TextStyle(color: Colors.white)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildJobsTab(),
                _buildApplicantsTab(),
                _buildStatsTab(),
              ],
            ),
    );
  }

  Widget _buildStatsCards() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _statCard('إجمالي الفرص', _totalJobs.toString(), Icons.work, Colors.blue),
          const SizedBox(width: 8),
          _statCard('فرص نشطة', _activeJobs.toString(), Icons.check_circle, Colors.green),
          const SizedBox(width: 8),
          _statCard('مغلقة', _closedJobs.toString(), Icons.cancel, Colors.red),
          const SizedBox(width: 8),
          _statCard('المتقدمين', _totalApplicants.toString(), Icons.people, Colors.orange),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 4),
              Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJobsTab() {
    return Column(
      children: [
        _buildStatsCards(),
        // Filter chips
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _filterChip('الكل', 'all'),
              const SizedBox(width: 8),
              _filterChip('نشطة', 'active'),
              const SizedBox(width: 8),
              _filterChip('مغلقة', 'closed'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _filteredJobs.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filteredJobs.length,
                  itemBuilder: (ctx, i) => _buildJobCard(_filteredJobs[i]),
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _filter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _filter = value),
      selectedColor: AppConstants.primaryColor.withOpacity(0.2),
      checkmarkColor: AppConstants.primaryColor,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.work_off, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('لا توجد فرص وظيفية', style: TextStyle(fontSize: 18, color: Colors.grey)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showAddJobDialog,
            icon: const Icon(Icons.add),
            label: const Text('إضافة فرصة جديدة'),
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor, foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(Map<String, dynamic> job) {
    final isActive = job['status'] == 'active' || job['status'] == 'مفتوحة';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showJobDetails(job),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.work, color: AppConstants.primaryColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(job['title'] ?? 'بدون عنوان', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(job['job_type'] ?? 'وظيفة', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isActive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(isActive ? 'نشطة' : 'مغلقة', style: TextStyle(color: isActive ? Colors.green : Colors.red, fontSize: 12)),
                  ),
                ],
              ),
              if (job['required_skills'] != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: (job['required_skills'] as String).split(',').take(4).map((s) => Chip(
                    label: Text(s.trim(), style: const TextStyle(fontSize: 11)),
                    backgroundColor: Colors.grey[100],
                    visualDensity: VisualDensity.compact,
                  )).toList(),
                ),
              ],
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _actionButton(Icons.edit, 'تعديل', () => _showEditJobDialog(job)),
                  _actionButton(Icons.copy, 'نسخ', () => _duplicateJob(job)),
                  _actionButton(isActive ? Icons.pause : Icons.play_arrow, isActive ? 'إيقاف' : 'تفعيل', () => _toggleJobStatus(job)),
                  _actionButton(Icons.delete, 'حذف', () => _deleteJob(job), color: Colors.red),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton(IconData icon, String label, VoidCallback onTap, {Color? color}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color ?? Colors.grey[700]),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, color: color ?? Colors.grey[700])),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicantsTab() {
    return const Center(child: Text('قريباً - صفحة المتقدمين'));
  }

  Widget _buildStatsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text('إحصائيات الفرص', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _bigStat('إجمالي الفرص', _totalJobs, Icons.work),
                      _bigStat('فرص نشطة', _activeJobs, Icons.check_circle),
                      _bigStat('المتقدمين', _totalApplicants, Icons.people),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bigStat(String label, int value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 40, color: AppConstants.primaryColor),
        const SizedBox(height: 8),
        Text('$value', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }

  void _showAddJobDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final skillsController = TextEditingController();
    String jobType = 'وظيفة';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            width: 500,
            constraints: const BoxConstraints(maxHeight: 600),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppConstants.primaryColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
                  child: Row(
                    children: [
                      const Icon(Icons.add_business, color: Colors.white),
                      const SizedBox(width: 8),
                      const Text('إضافة فرصة جديدة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      const Spacer(),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(controller: titleController, decoration: const InputDecoration(labelText: 'عنوان الفرصة *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.title))),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: jobType,
                          decoration: const InputDecoration(labelText: 'نوع الفرصة', border: OutlineInputBorder(), prefixIcon: Icon(Icons.category)),
                          items: ['وظيفة', 'تدريب', 'تطوع', 'مشروع'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                          onChanged: (v) => setDialogState(() => jobType = v ?? 'وظيفة'),
                        ),
                        const SizedBox(height: 16),
                        TextField(controller: descController, maxLines: 3, decoration: const InputDecoration(labelText: 'وصف الفرصة', border: OutlineInputBorder(), prefixIcon: Icon(Icons.description))),
                        const SizedBox(height: 16),
                        TextField(controller: skillsController, decoration: const InputDecoration(labelText: 'المهارات المطلوبة (مفصولة بفواصل)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.psychology), hintText: 'Python, SQL, Flutter')),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.grey[300]!))),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(icon: const Icon(Icons.close), label: const Text('إلغاء'), onPressed: () => Navigator.pop(ctx)),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.save, color: Colors.white),
                        label: const Text('حفظ الفرصة', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
                        onPressed: () async {
                          if (titleController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى إدخال عنوان الفرصة'), backgroundColor: Colors.red));
                            return;
                          }
                          try {
                            await _db.query(
                              '''INSERT INTO job_opportunities (company_id, title, description, job_type, required_skills, status, created_at) 
                                 VALUES (@companyId, @title, @desc, @type, @skills, 'active', NOW())''',
                              params: {
                                'companyId': widget.companyId,
                                'title': titleController.text,
                                'desc': descController.text,
                                'type': jobType,
                                'skills': skillsController.text,
                              },
                            );
                            Navigator.pop(ctx);
                            _loadData();
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضافة الفرصة بنجاح'), backgroundColor: Colors.green));
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
                          }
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
    );
  }

  void _showEditJobDialog(Map<String, dynamic> job) {
    final titleController = TextEditingController(text: job['title']);
    final descController = TextEditingController(text: job['description'] ?? '');
    final skillsController = TextEditingController(text: job['required_skills'] ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل الفرصة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: const InputDecoration(labelText: 'العنوان', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: descController, maxLines: 3, decoration: const InputDecoration(labelText: 'الوصف', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: skillsController, decoration: const InputDecoration(labelText: 'المهارات', border: OutlineInputBorder())),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              try {
                await _db.query(
                  'UPDATE job_opportunities SET title = @title, description = @desc, required_skills = @skills WHERE id = @id',
                  params: {'id': job['id'], 'title': titleController.text, 'desc': descController.text, 'skills': skillsController.text},
                );
                Navigator.pop(ctx);
                _loadData();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم التحديث'), backgroundColor: Colors.green));
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showJobDetails(Map<String, dynamic> job) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(20),
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Text(job['title'] ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(job['job_type'] ?? '', style: TextStyle(color: Colors.grey[600])),
            const Divider(height: 32),
            if (job['description'] != null) ...[
              const Text('الوصف', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(job['description']),
              const SizedBox(height: 16),
            ],
            if (job['required_skills'] != null) ...[
              const Text('المهارات المطلوبة', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (job['required_skills'] as String).split(',').map((s) => Chip(label: Text(s.trim()))).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _toggleJobStatus(Map<String, dynamic> job) async {
    final isActive = job['status'] == 'active' || job['status'] == 'مفتوحة';
    final newStatus = isActive ? 'closed' : 'active';
    try {
      await _db.query('UPDATE job_opportunities SET status = @status WHERE id = @id', params: {'id': job['id'], 'status': newStatus});
      _loadData();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isActive ? 'تم إيقاف الفرصة' : 'تم تفعيل الفرصة'), backgroundColor: Colors.green));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _duplicateJob(Map<String, dynamic> job) async {
    try {
      await _db.query(
        '''INSERT INTO job_opportunities (company_id, title, description, job_type, required_skills, status, created_at) 
           VALUES (@companyId, @title, @desc, @type, @skills, 'active', NOW())''',
        params: {
          'companyId': widget.companyId,
          'title': '${job['title']} (نسخة)',
          'desc': job['description'] ?? '',
          'type': job['job_type'] ?? 'وظيفة',
          'skills': job['required_skills'] ?? '',
        },
      );
      _loadData();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ الفرصة'), backgroundColor: Colors.green));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _deleteJob(Map<String, dynamic> job) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف "${job['title']}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: const Text('حذف', style: TextStyle(color: Colors.white))),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _db.query('DELETE FROM job_opportunities WHERE id = @id', params: {'id': job['id']});
        _loadData();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف الفرصة'), backgroundColor: Colors.green));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
