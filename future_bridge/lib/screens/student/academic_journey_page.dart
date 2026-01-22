import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/academic_journey_service.dart';

class AcademicJourneyPage extends StatefulWidget {
  final int studentId;

  const AcademicJourneyPage({super.key, required this.studentId});

  @override
  State<AcademicJourneyPage> createState() => _AcademicJourneyPageState();
}

class _AcademicJourneyPageState extends State<AcademicJourneyPage> {
  final AcademicJourneyService _service = AcademicJourneyService();
  Map<int, List<Map<String, dynamic>>> _coursesByYear = {};
  List<Map<String, dynamic>> _evaluations = [];
  Map<String, int> _stats = {'courses': 0, 'skills': 0, 'evaluations': 0};
  List<Map<String, dynamic>> _availableCourses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final courses = await _service.getStudentCoursesByYear(widget.studentId);
    final evaluations = await _service.getStudentEvaluations(widget.studentId);
    final stats = await _service.getJourneyStats(widget.studentId);
    final available = await _service.getAvailableCourses(widget.studentId);
    
    setState(() {
      _coursesByYear = courses;
      _evaluations = evaluations;
      _stats = stats;
      _availableCourses = available;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('رحلتي الدراسية'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddCourseDialog,
            tooltip: 'إضافة مقرر',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    _buildStatsSection(),
                    _buildTimelineSection(),
                    if (_evaluations.isNotEmpty) _buildEvaluationsSection(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatsSection() {
    return Container(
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
            'ملخص رحلتي الدراسية',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatCard('المقررات', _stats['courses'] ?? 0, Icons.book),
              _buildStatCard('المهارات', _stats['skills'] ?? 0, Icons.star),
              _buildStatCard('التقييمات', _stats['evaluations'] ?? 0, Icons.assessment),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, int value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 8),
          Text(
            value.toString(),
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineSection() {
    if (_coursesByYear.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.school, size: 60, color: Colors.grey[400]),
              const SizedBox(height: 16),
              const Text('لم تضف أي مقررات بعد', style: TextStyle(color: Colors.grey, fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _showAddCourseDialog,
                icon: const Icon(Icons.add),
                label: const Text('إضافة مقرر'),
              ),
            ],
          ),
        ),
      );
    }

    final sortedYears = _coursesByYear.keys.toList()..sort();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('رحلتي عبر السنوات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...sortedYears.map((year) => _buildYearSection(year, _coursesByYear[year]!)),
        ],
      ),
    );
  }

  Widget _buildYearSection(int year, List<Map<String, dynamic>> courses) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Year header with timeline marker
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppConstants.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    year.toString(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'السنة $year',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppConstants.secondaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${courses.length} مقرر',
                  style: TextStyle(fontSize: 12, color: AppConstants.primaryColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Courses list
          ...courses.map((course) => _buildCourseCard(course)),
        ],
      ),
    );
  }

  Widget _buildCourseCard(Map<String, dynamic> course) {
    final skills = course['skills'] as List<Map<String, dynamic>>? ?? [];
    
    return Card(
      margin: const EdgeInsets.only(right: 20, bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppConstants.secondaryColor,
          child: Text(
            (course['code'] ?? 'C').toString().substring(0, 2),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
        title: Text(course['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${course['code']} • الفصل ${course['semester'] ?? 1}'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (course['grade'] != null) ...[
                  Row(
                    children: [
                      const Icon(Icons.grade, size: 16, color: Colors.amber),
                      const SizedBox(width: 8),
                      Text('الدرجة: ${course['grade']}', style: const TextStyle(fontWeight: FontWeight.w500)),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                if (skills.isNotEmpty) ...[
                  const Text('المهارات المكتسبة:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: skills.map((skill) => _buildSkillChip(skill)).toList(),
                  ),
                ] else
                  const Text('لا توجد مهارات مرتبطة', style: TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillChip(Map<String, dynamic> skill) {
    final level = skill['evaluation_level'] as int?;
    final evaluator = skill['evaluator_name'] as String?;
    
    Color chipColor = Colors.grey;
    String levelText = '';
    
    if (level != null) {
      switch (level) {
        case 1: chipColor = Colors.red; levelText = 'مبتدئ'; break;
        case 2: chipColor = Colors.orange; levelText = 'نامي'; break;
        case 3: chipColor = Colors.blue; levelText = 'كفء'; break;
        case 4: chipColor = Colors.green; levelText = 'متقدم'; break;
      }
    }

    return GestureDetector(
      onTap: () {
        if (level != null && evaluator != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تقييم من: $evaluator'),
              backgroundColor: chipColor,
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: chipColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: chipColor.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              skill['name'] ?? '',
              style: TextStyle(color: chipColor, fontWeight: FontWeight.w500, fontSize: 12),
            ),
            if (levelText.isNotEmpty) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: chipColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  levelText,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEvaluationsSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('تقييمات الشركات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ..._evaluations.take(5).map((eval) => _buildEvaluationCard(eval)),
          if (_evaluations.length > 5)
            Center(
              child: TextButton(
                onPressed: () => _showAllEvaluations(),
                child: Text('عرض الكل (${_evaluations.length})'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEvaluationCard(Map<String, dynamic> eval) {
    final level = eval['level'] as int? ?? 1;
    Color levelColor;
    String levelName;
    
    switch (level) {
      case 1: levelColor = Colors.red; levelName = 'مبتدئ'; break;
      case 2: levelColor = Colors.orange; levelName = 'نامي'; break;
      case 3: levelColor = Colors.blue; levelName = 'كفء'; break;
      case 4: levelColor = Colors.green; levelName = 'متقدم'; break;
      default: levelColor = Colors.grey; levelName = 'غير محدد';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: levelColor,
          child: Text(level.toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        title: Text(eval['skill_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('من: ${eval['company_name'] ?? 'شركة'}'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: levelColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(levelName, style: TextStyle(color: levelColor, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  void _showAddCourseDialog() {
    int? selectedCourseId;
    int selectedYear = DateTime.now().year;
    int selectedSemester = 1;
    String? grade;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20, right: 20, top: 20,
        ),
        child: StatefulBuilder(
          builder: (context, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('إضافة مقرر لرحلتي', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              
              // Course dropdown
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(
                  labelText: 'اختر المقرر',
                  border: OutlineInputBorder(),
                ),
                items: _availableCourses.map((course) => DropdownMenuItem<int>(
                  value: course['id'] as int,
                  child: Text('${course['code']} - ${course['title']}'),
                )).toList(),
                onChanged: (value) => setModalState(() => selectedCourseId = value),
              ),
              const SizedBox(height: 16),
              
              // Year and semester
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: 'السنة', border: OutlineInputBorder()),
                      value: selectedYear,
                      items: List.generate(5, (i) => DateTime.now().year - i)
                          .map((y) => DropdownMenuItem<int>(value: y, child: Text(y.toString())))
                          .toList(),
                      onChanged: (value) => setModalState(() => selectedYear = value ?? selectedYear),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: 'الفصل', border: OutlineInputBorder()),
                      value: selectedSemester,
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('الأول')),
                        DropdownMenuItem(value: 2, child: Text('الثاني')),
                        DropdownMenuItem(value: 3, child: Text('الصيفي')),
                      ],
                      onChanged: (value) => setModalState(() => selectedSemester = value ?? 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Grade
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'الدرجة (اختياري)',
                  border: OutlineInputBorder(),
                  hintText: 'مثال: A, B+, 85',
                ),
                onChanged: (value) => grade = value,
              ),
              const SizedBox(height: 24),
              
              // Submit button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedCourseId == null ? null : () async {
                    final success = await _service.addCourseToJourney(
                      widget.studentId,
                      selectedCourseId!,
                      selectedYear,
                      selectedSemester,
                      grade,
                    );
                    Navigator.pop(context);
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تمت إضافة المقرر بنجاح'), backgroundColor: Colors.green),
                      );
                      _loadData();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('فشل في إضافة المقرر'), backgroundColor: Colors.red),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('إضافة', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showAllEvaluations() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('جميع التقييمات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _evaluations.length,
                itemBuilder: (context, index) => _buildEvaluationCard(_evaluations[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
