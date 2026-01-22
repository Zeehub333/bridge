import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/job_service.dart';

class JobMarketManagementPage extends StatefulWidget {
  final int companyId;

  const JobMarketManagementPage({super.key, required this.companyId});

  @override
  State<JobMarketManagementPage> createState() => _JobMarketManagementPageState();
}

class _JobMarketManagementPageState extends State<JobMarketManagementPage> {
  final JobService _jobService = JobService();
  List<Map<String, dynamic>> _jobs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadJobs();
  }

  Future<void> _loadJobs() async {
    setState(() => _isLoading = true);
    final jobs = await _jobService.getJobsByCompany(widget.companyId);
    setState(() {
      _jobs = jobs;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الفرص الوظيفية'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadJobs,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _jobs.isEmpty
              ? _buildEmptyState()
              : _buildJobList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showJobDialog(),
        backgroundColor: AppConstants.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('إضافة فرصة', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.work_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text('لا توجد فرص وظيفية', style: TextStyle(fontSize: 18, color: Colors.grey)),
          const SizedBox(height: 8),
          const Text('اضغط على زر الإضافة لنشر فرصة جديدة', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildJobList() {
    return RefreshIndicator(
      onRefresh: _loadJobs,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _jobs.length,
        itemBuilder: (context, index) {
          final job = _jobs[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppConstants.primaryColor,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.work, color: Colors.white),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          job['title'] ?? '',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      PopupMenuButton(
                        iconColor: Colors.white,
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit, color: Colors.blue),
                                SizedBox(width: 8),
                                Text('تعديل'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red),
                                SizedBox(width: 8),
                                Text('حذف'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'applications',
                            child: Row(
                              children: [
                                Icon(Icons.people, color: Colors.green),
                                SizedBox(width: 8),
                                Text('المتقدمين'),
                              ],
                            ),
                          ),
                        ],
                        onSelected: (value) {
                          if (value == 'edit') {
                            _showJobDialog(job: job);
                          } else if (value == 'delete') {
                            _confirmDelete(job);
                          } else if (value == 'applications') {
                            _showApplications(job);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job['description'] ?? '',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      if (job['required_major'] != null)
                        Chip(
                          label: Text('التخصص: ${job['required_major']}'),
                          backgroundColor: AppConstants.secondaryColor.withOpacity(0.3),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            'تاريخ النشر: ${_formatDate(job['created_at'])}',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'غير محدد';
    return date.toString().substring(0, 10);
  }

  void _confirmDelete(Map<String, dynamic> job) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف الفرصة "${job['title']}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await _jobService.deleteJob(job['id']);
              if (success) {
                _loadJobs();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم حذف الفرصة'), backgroundColor: Colors.green),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showApplications(Map<String, dynamic> job) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المتقدمين لـ "${job['title']}"', style: Theme.of(context).textTheme.headlineSmall),
            const Divider(),
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.inbox, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('لا يوجد متقدمين حالياً', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showJobDialog({Map<String, dynamic>? job}) {
    final isEditing = job != null;
    final titleController = TextEditingController(text: job?['title'] ?? '');
    final descController = TextEditingController(text: job?['description'] ?? '');
    final majorController = TextEditingController(text: job?['required_major'] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'تعديل الفرصة' : 'إضافة فرصة جديدة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'عنوان الوظيفة *',
                  hintText: 'مثال: مطور Flutter',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'وصف الوظيفة *',
                  hintText: 'اكتب وصفاً تفصيلياً للوظيفة...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: majorController,
                decoration: const InputDecoration(
                  labelText: 'التخصص المطلوب',
                  hintText: 'مثال: علوم حاسب',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (titleController.text.isEmpty || descController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('يرجى ملء الحقول المطلوبة')),
                );
                return;
              }

              bool success;
              if (isEditing) {
                success = await _jobService.updateJob(
                  id: job!['id'],
                  title: titleController.text,
                  description: descController.text,
                  requiredMajor: majorController.text.isNotEmpty ? majorController.text : null,
                );
              } else {
                success = await _jobService.addJob(
                  companyId: widget.companyId,
                  title: titleController.text,
                  description: descController.text,
                  requiredMajor: majorController.text.isNotEmpty ? majorController.text : null,
                );
              }

              if (mounted) {
                Navigator.pop(context);
                if (success) {
                  _loadJobs();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isEditing ? 'تم تعديل الفرصة' : 'تمت إضافة الفرصة'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
            child: Text(isEditing ? 'حفظ' : 'نشر', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
