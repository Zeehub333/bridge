import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class ApplicantsPage extends StatefulWidget {
  final int companyId;
  final String companyName;

  const ApplicantsPage({
    super.key,
    required this.companyId,
    required this.companyName,
  });

  @override
  State<ApplicantsPage> createState() => _ApplicantsPageState();
}

class _ApplicantsPageState extends State<ApplicantsPage> {
  final DatabaseHelper _db = DatabaseHelper();
  List<Map<String, dynamic>> _applications = [];
  List<Map<String, dynamic>> _jobs = [];
  bool _isLoading = true;
  String _statusFilter = 'all';
  int? _selectedJobId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Load jobs
      final jobs = await _db.query(
        'SELECT id, title FROM job_opportunities WHERE company_id = @companyId ORDER BY created_at DESC',
        params: {'companyId': widget.companyId},
      );
      _jobs = jobs.map((r) => r.toColumnMap()).toList();

      // Load applications with student info
      String query = '''
        SELECT ja.*, jo.title as job_title, u.full_name, u.email, s.major, s.college_name
        FROM job_applications ja
        JOIN job_opportunities jo ON ja.opportunity_id = jo.id
        JOIN users u ON ja.student_id = u.id
        LEFT JOIN students s ON ja.student_id = s.user_id
        WHERE jo.company_id = @companyId
      ''';
      
      if (_selectedJobId != null) {
        query += ' AND ja.opportunity_id = @jobId';
      }
      if (_statusFilter != 'all') {
        query += ' AND ja.status = @status';
      }
      query += ' ORDER BY ja.applied_at DESC';

      final apps = await _db.query(query, params: {
        'companyId': widget.companyId,
        if (_selectedJobId != null) 'jobId': _selectedJobId,
        if (_statusFilter != 'all') 'status': _statusFilter,
      });
      _applications = apps.map((r) => r.toColumnMap()).toList();
    } catch (e) {
      debugPrint('Error loading applications: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلبات التقديم'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Filters
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[100],
            child: Column(
              children: [
                // Job filter
                DropdownButtonFormField<int?>(
                  value: _selectedJobId,
                  decoration: const InputDecoration(
                    labelText: 'الفرصة الوظيفية',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.work),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('جميع الفرص')),
                    ..._jobs.map((j) => DropdownMenuItem(value: j['id'] as int, child: Text(j['title'] ?? ''))),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedJobId = v);
                    _loadData();
                  },
                ),
                const SizedBox(height: 12),
                // Status filter
                Row(
                  children: [
                    _statusChip('الكل', 'all'),
                    const SizedBox(width: 8),
                    _statusChip('قيد المراجعة', 'pending'),
                    const SizedBox(width: 8),
                    _statusChip('مقبول', 'accepted'),
                    const SizedBox(width: 8),
                    _statusChip('مرفوض', 'rejected'),
                  ],
                ),
              ],
            ),
          ),
          // Applications list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _applications.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _applications.length,
                        itemBuilder: (ctx, i) => _buildApplicationCard(_applications[i]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String label, String value) {
    final isSelected = _statusFilter == value;
    Color chipColor = Colors.grey;
    if (value == 'pending') chipColor = Colors.orange;
    if (value == 'accepted') chipColor = Colors.green;
    if (value == 'rejected') chipColor = Colors.red;

    return FilterChip(
      label: Text(label, style: TextStyle(color: isSelected ? Colors.white : null)),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _statusFilter = value);
        _loadData();
      },
      selectedColor: chipColor,
      checkmarkColor: Colors.white,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text('لا توجد طلبات تقديم', style: TextStyle(fontSize: 18, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildApplicationCard(Map<String, dynamic> app) {
    final status = app['status'] ?? 'pending';
    Color statusColor = Colors.orange;
    String statusText = 'قيد المراجعة';
    
    if (status == 'accepted') {
      statusColor = Colors.green;
      statusText = 'مقبول';
    } else if (status == 'rejected') {
      statusColor = Colors.red;
      statusText = 'مرفوض';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showApplicationDetails(app),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                    child: Text(
                      (app['full_name'] ?? 'U')[0].toUpperCase(),
                      style: const TextStyle(color: AppConstants.primaryColor, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app['full_name'] ?? 'بدون اسم', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(app['major'] ?? 'غير محدد', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    const Icon(Icons.work_outline, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(child: Text(app['job_title'] ?? '', style: const TextStyle(fontSize: 13))),
                  ],
                ),
              ),
              if (status == 'pending') ...[
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _updateApplicationStatus(app, 'rejected'),
                        icon: const Icon(Icons.close, color: Colors.red),
                        label: const Text('رفض', style: TextStyle(color: Colors.red)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _updateApplicationStatus(app, 'accepted'),
                        icon: const Icon(Icons.check, color: Colors.white),
                        label: const Text('قبول', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showApplicationDetails(Map<String, dynamic> app) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(20),
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            // Header
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                  child: Text((app['full_name'] ?? 'U')[0].toUpperCase(), style: const TextStyle(fontSize: 24, color: AppConstants.primaryColor, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(app['full_name'] ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text(app['email'] ?? '', style: TextStyle(color: Colors.grey[600])),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 32),
            _detailRow(Icons.school, 'التخصص', app['major'] ?? 'غير محدد'),
            _detailRow(Icons.business, 'الكلية', app['college_name'] ?? 'غير محددة'),
            _detailRow(Icons.work, 'الفرصة', app['job_title'] ?? ''),
            const SizedBox(height: 24),
            // Notes section
            const Text('ملاحظات داخلية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            TextField(
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'أضف ملاحظات على هذا الطلب...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 24),
            // Actions
            if (app['status'] == 'pending') ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _updateApplicationStatus(app, 'rejected');
                      },
                      icon: const Icon(Icons.close, color: Colors.red),
                      label: const Text('رفض الطلب'),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red, padding: const EdgeInsets.all(16)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _updateApplicationStatus(app, 'accepted');
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('قبول الطلب'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: () => _sendInterviewInvitation(app),
              icon: const Icon(Icons.calendar_today),
              label: const Text('إرسال دعوة مقابلة'),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Text('$label: ', style: const TextStyle(color: Colors.grey)),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Future<void> _updateApplicationStatus(Map<String, dynamic> app, String newStatus) async {
    try {
      await _db.query(
        'UPDATE job_applications SET status = @status WHERE id = @id',
        params: {'id': app['id'], 'status': newStatus},
      );
      _loadData();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newStatus == 'accepted' ? 'تم قبول الطلب' : 'تم رفض الطلب'),
          backgroundColor: newStatus == 'accepted' ? Colors.green : Colors.red,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _sendInterviewInvitation(Map<String, dynamic> app) async {
    final dateController = TextEditingController();
    final timeController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إرسال دعوة مقابلة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('إرسال دعوة مقابلة إلى: ${app['full_name']}'),
              const SizedBox(height: 16),
              TextField(controller: dateController, decoration: const InputDecoration(labelText: 'التاريخ', border: OutlineInputBorder(), prefixIcon: Icon(Icons.calendar_today)), readOnly: true, onTap: () async {
                final date = await showDatePicker(context: context, initialDate: DateTime.now().add(const Duration(days: 1)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 90)));
                if (date != null) dateController.text = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
              }),
              const SizedBox(height: 12),
              TextField(controller: timeController, decoration: const InputDecoration(labelText: 'الوقت', border: OutlineInputBorder(), prefixIcon: Icon(Icons.access_time)), readOnly: true, onTap: () async {
                final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 10, minute: 0));
                if (time != null) timeController.text = time.format(context);
              }),
              const SizedBox(height: 12),
              TextField(controller: notesController, maxLines: 2, decoration: const InputDecoration(labelText: 'ملاحظات إضافية', border: OutlineInputBorder())),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال دعوة المقابلة'), backgroundColor: Colors.green));
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
            child: const Text('إرسال', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
