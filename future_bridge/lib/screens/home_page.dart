import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../services/job_service.dart';
import '../services/student_service.dart';
import 'student/cv_builder_page.dart';

class HomePage extends StatefulWidget {
  final int userId;
  final String userRole;

  const HomePage({super.key, required this.userId, required this.userRole});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final JobService _jobService = JobService();
  final StudentService _studentService = StudentService();
  List<Map<String, dynamic>> _jobs = [];
  List<Map<String, dynamic>> _matchedStudents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    if (widget.userRole == 'company') {
      // For companies: load matched students based on industry
      final students = await _studentService.getStudentsForCompany(widget.userId);
      setState(() {
        _matchedStudents = students;
        _isLoading = false;
      });
    } else {
      // For students and colleges: load job listings
      final jobs = await _jobService.getAllJobs();
      setState(() {
        _jobs = jobs;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Company view: show matched student CVs
    if (widget.userRole == 'company') {
      return _buildCompanyHomeView();
    }

    // Student/College view: show job listings
    return _buildJobListingsView();
  }

  // ==================== Company Home View ====================
  Widget _buildCompanyHomeView() {
    return Column(
      children: [
        // Header with stats
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppConstants.primaryColor, AppConstants.primaryColor.withOpacity(0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'الكفاءات المتوافقة مع مجالك',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_matchedStudents.length} طالب متطابق مع متطلباتك',
                style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14),
              ),
            ],
          ),
        ),
        
        // Student cards
        Expanded(
          child: _matchedStudents.isEmpty
              ? _buildEmptyStudentsState()
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _matchedStudents.length,
                    itemBuilder: (context, index) {
                      return _buildStudentCVCard(_matchedStudents[index]);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyStudentsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'لا يوجد طلاب متطابقين حالياً',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'جرب توسيع نطاق المهارات المطلوبة',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            label: const Text('تحديث'),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCVCard(Map<String, dynamic> student) {
    final skills = student['skills'] as List<dynamic>? ?? [];
    final fullName = student['full_name'] ?? 'طالب';
    final email = student['email'] ?? '';
    final academicLevel = student['academic_level'] ?? 0;
    final bio = student['bio'] ?? '';
    final avgProficiency = student['avg_proficiency'];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showStudentDetails(student),
        child: Column(
          children: [
            // Header with gradient
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppConstants.primaryColor.withOpacity(0.9),
                    AppConstants.primaryColor.withOpacity(0.7),
                  ],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  // Avatar
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Text(
                      fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Name and email
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  // Match score
                  if (avgProficiency != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${avgProficiency.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            
            // Body content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Academic Level
                  Row(
                    children: [
                      const Icon(Icons.school, size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        'المستوى الأكاديمي: $academicLevel',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                  
                  // Bio
                  if (bio.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      bio,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                  
                  // Skills
                  if (skills.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'المهارات:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: skills.take(5).map<Widget>((skill) {
                        final proficiency = skill['proficiency'] ?? 0;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getSkillColor(proficiency).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _getSkillColor(proficiency).withOpacity(0.5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                skill['name'] ?? '',
                                style: TextStyle(
                                  color: _getSkillColor(proficiency),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$proficiency%',
                                style: TextStyle(
                                  color: _getSkillColor(proficiency),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    if (skills.length > 5)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '+${skills.length - 5} مهارة أخرى',
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ),
                  ],
                  
                  // Action buttons
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showStudentDetails(student),
                          icon: const Icon(Icons.visibility),
                          label: const Text('عرض الملف الكامل'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppConstants.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _contactStudent(student),
                          icon: const Icon(Icons.mail_outline),
                          label: const Text('تواصل'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppConstants.primaryColor,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getSkillColor(int proficiency) {
    if (proficiency >= 80) return Colors.green;
    if (proficiency >= 60) return Colors.blue;
    if (proficiency >= 40) return Colors.orange;
    return Colors.red;
  }

  void _showStudentDetails(Map<String, dynamic> student) {
    final skills = student['skills'] as List<dynamic>? ?? [];
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Profile header
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: AppConstants.primaryColor,
                        child: Text(
                          (student['full_name'] ?? 'U')[0].toUpperCase(),
                          style: const TextStyle(fontSize: 36, color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        student['full_name'] ?? '',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        student['email'] ?? '',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // Academic info
                _buildDetailSection('المعلومات الأكاديمية', [
                  _buildDetailRow(Icons.school, 'المستوى', 'المستوى ${student['academic_level'] ?? 0}'),
                  _buildDetailRow(Icons.badge, 'الرقم الجامعي', student['student_university_id'] ?? 'غير محدد'),
                ]),
                
                // Bio
                if (student['bio'] != null && student['bio'].toString().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildDetailSection('نبذة عني', [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(student['bio']),
                    ),
                  ]),
                ],
                
                // Skills
                const SizedBox(height: 16),
                const Text(
                  'المهارات',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (skills.isEmpty)
                  const Text('لا توجد مهارات مسجلة', style: TextStyle(color: Colors.grey))
                else
                  ...skills.map<Widget>((skill) {
                    final proficiency = skill['proficiency'] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(skill['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w500)),
                              Text('$proficiency%', style: TextStyle(color: _getSkillColor(proficiency))),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: proficiency / 100,
                              backgroundColor: Colors.grey[200],
                              color: _getSkillColor(proficiency),
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                
                // Actions
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _contactStudent(student),
                    icon: const Icon(Icons.mail),
                    label: const Text('إرسال رسالة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: AppConstants.primaryColor),
      title: Text(label),
      trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
    );
  }

  void _contactStudent(Map<String, dynamic> student) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('جاري فتح المحادثة مع ${student['full_name']}...'),
        backgroundColor: AppConstants.primaryColor,
      ),
    );
    // TODO: Navigate to messaging page
  }

  // ==================== Job Listings View ====================
  Widget _buildJobListingsView() {
    if (_jobs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.work_off, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text('لا توجد فرص عمل متاحة حالياً', style: TextStyle(fontSize: 18, color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('تحديث'),
            ),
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
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppConstants.primaryColor, AppConstants.primaryColor.withOpacity(0.7)],
                    ),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Center(
                    child: Icon(Icons.work, size: 50, color: Colors.white.withOpacity(0.8)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job['title'] ?? 'وظيفة',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.business, size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(job['company_name'] ?? 'شركة', style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                      if (job['required_major'] != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.school, size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text('التخصص: ${job['required_major']}', style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        job['description'] ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 16),
                      if (widget.userRole == 'student')
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => _applyToJob(job['id']),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppConstants.primaryColor,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('تقديم الآن'),
                          ),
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

  Future<void> _applyToJob(int jobId) async {
    final success = await _jobService.applyToJob(jobId, widget.userId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'تم تقديم طلبك بنجاح!' : 'فشل في تقديم الطلب'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }
}
