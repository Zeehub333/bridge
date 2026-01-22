import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/experience_service.dart';

class ExperiencePage extends StatefulWidget {
  final int studentId;

  const ExperiencePage({super.key, required this.studentId});

  @override
  State<ExperiencePage> createState() => _ExperiencePageState();
}

class _ExperiencePageState extends State<ExperiencePage> {
  final ExperienceService _experienceService = ExperienceService();
  List<Map<String, dynamic>> _experiences = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExperiences();
  }

  Future<void> _loadExperiences() async {
    setState(() => _isLoading = true);
    final experiences = await _experienceService.getStudentExperiences(widget.studentId);
    setState(() {
      _experiences = experiences;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الخبرات المهنية'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _experiences.isEmpty
              ? _buildEmptyState()
              : _buildExperienceList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExperienceDialog,
        backgroundColor: AppConstants.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('إضافة خبرة', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.work_history_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text('لم تضف أي خبرات بعد', style: TextStyle(fontSize: 18, color: Colors.grey)),
          const SizedBox(height: 8),
          const Text('أضف خبراتك العملية لتعزيز سيرتك الذاتية', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildExperienceList() {
    return RefreshIndicator(
      onRefresh: _loadExperiences,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _experiences.length,
        itemBuilder: (context, index) {
          final exp = _experiences[index];
          return Dismissible(
            key: Key('${exp['id']}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 20),
              color: Colors.red,
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            onDismissed: (direction) async {
              await _experienceService.deleteExperience(exp['id']);
              _loadExperiences();
            },
            child: Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                  child: const Icon(Icons.business, color: AppConstants.primaryColor),
                ),
                title: Text(exp['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exp['company_name'] ?? ''),
                    Text(
                      '${_formatDate(exp['start_date'])} - ${_formatDate(exp['end_date'], fallback: 'الآن')}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatDate(dynamic date, {String? fallback}) {
    if (date == null) return fallback ?? '';
    return date.toString().substring(0, 7); // YYYY-MM
  }

  void _showAddExperienceDialog() {
    final titleController = TextEditingController();
    final companyController = TextEditingController();
    final descController = TextEditingController();
    DateTime startDate = DateTime.now();
    DateTime? endDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('إضافة خبرة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'المسمى الوظيفي *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: companyController,
                  decoration: const InputDecoration(labelText: 'اسم الشركة *'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: startDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => startDate = picked);
                          }
                        },
                        child: Text('من: ${_formatDate(startDate)}'),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: endDate ?? DateTime.now(),
                            firstDate: startDate,
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => endDate = picked);
                          }
                        },
                        child: Text('إلى: ${_formatDate(endDate, fallback: 'الآن')}'),
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'الوصف'),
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
                if (titleController.text.isEmpty || companyController.text.isEmpty) {
                  return;
                }
                
                await _experienceService.addExperience(
                  studentId: widget.studentId,
                  title: titleController.text,
                  companyName: companyController.text,
                  startDate: startDate,
                  endDate: endDate,
                  description: descController.text,
                );

                if (mounted) {
                  Navigator.pop(context);
                  _loadExperiences();
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}
