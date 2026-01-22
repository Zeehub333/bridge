import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/skill_evaluation_service.dart';

class SkillEvaluationPage extends StatefulWidget {
  final int companyId;

  const SkillEvaluationPage({super.key, required this.companyId});

  @override
  State<SkillEvaluationPage> createState() => _SkillEvaluationPageState();
}

class _SkillEvaluationPageState extends State<SkillEvaluationPage> {
  final SkillEvaluationService _service = SkillEvaluationService();
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _evaluations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final students = await _service.getStudents();
    final evaluations = await _service.getCompanyEvaluations(widget.companyId);
    setState(() {
      _students = students;
      _evaluations = evaluations;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقييم المهارات'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    _buildHeader(),
                    _buildNewEvaluationCard(),
                    const SizedBox(height: 24),
                    _buildEvaluationsHistory(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppConstants.primaryColor, AppConstants.primaryColor.withOpacity(0.8)],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.assessment, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تقييم مهارات الطلاب',
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(
                  'باستخدام مقياس Rubrics (4 مستويات)',
                  style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewEvaluationCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.add_circle, color: AppConstants.primaryColor),
                const SizedBox(width: 8),
                const Text('إضافة تقييم جديد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showEvaluationDialog(),
                icon: const Icon(Icons.rate_review),
                label: const Text('تقييم طالب'),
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
    );
  }

  Widget _buildEvaluationsHistory() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('سجل التقييمات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('${_evaluations.length} تقييم', style: const TextStyle(color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 12),
          if (_evaluations.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.history, size: 60, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    const Text('لا توجد تقييمات سابقة', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            )
          else
            ..._evaluations.map((eval) => _buildEvaluationCard(eval)),
          const SizedBox(height: 20),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: levelColor,
          child: Text(level.toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        title: Text(eval['skill_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(eval['student_name'] ?? ''),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: levelColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(levelName, style: TextStyle(color: levelColor, fontWeight: FontWeight.w600, fontSize: 12)),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _confirmDelete(eval['id'] as int),
            ),
          ],
        ),
        onTap: () {
          if (eval['notes'] != null && eval['notes'].toString().isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('ملاحظات: ${eval['notes']}')),
            );
          }
        },
      ),
    );
  }

  void _showEvaluationDialog() {
    int? selectedStudentId;
    int? selectedSkillId;
    int selectedLevel = 1;
    String notes = '';
    List<Map<String, dynamic>> studentSkills = [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20, right: 20, top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تقييم مهارة طالب', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),

                // Student dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(labelText: 'اختر الطالب', border: OutlineInputBorder()),
                  items: _students.map((s) => DropdownMenuItem<int>(
                    value: s['id'] as int,
                    child: Text(s['full_name'] ?? ''),
                  )).toList(),
                  onChanged: (value) async {
                    if (value != null) {
                      final skills = await _service.getStudentSkills(value);
                      setModalState(() {
                        selectedStudentId = value;
                        studentSkills = skills;
                        selectedSkillId = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Skill dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(labelText: 'اختر المهارة', border: OutlineInputBorder()),
                  value: selectedSkillId,
                  items: studentSkills.map((s) => DropdownMenuItem<int>(
                    value: s['id'] as int,
                    child: Text('${s['name']} (${s['course_code'] ?? ''})'),
                  )).toList(),
                  onChanged: (value) => setModalState(() => selectedSkillId = value),
                ),
                const SizedBox(height: 20),

                // Rubrics levels
                const Text('مستوى التقييم:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ..._buildRubricLevels(selectedLevel, (level) => setModalState(() => selectedLevel = level)),
                const SizedBox(height: 16),

                // Notes
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                  onChanged: (value) => notes = value,
                ),
                const SizedBox(height: 24),

                // Submit
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (selectedStudentId == null || selectedSkillId == null) ? null : () async {
                      final success = await _service.addEvaluation(
                        widget.companyId,
                        selectedStudentId!,
                        selectedSkillId!,
                        selectedLevel,
                        notes.isEmpty ? null : notes,
                      );
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success ? 'تم حفظ التقييم بنجاح' : 'فشل في حفظ التقييم'),
                          backgroundColor: success ? Colors.green : Colors.red,
                        ),
                      );
                      if (success) _loadData();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('حفظ التقييم', style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRubricLevels(int selected, Function(int) onSelect) {
    final levels = [
      {'level': 1, 'name': 'مبتدئ', 'desc': 'يحتاج إلى دعم كبير', 'color': Colors.red},
      {'level': 2, 'name': 'نامي', 'desc': 'يحتاج إلى بعض التوجيه', 'color': Colors.orange},
      {'level': 3, 'name': 'كفء', 'desc': 'يعمل باستقلالية', 'color': Colors.blue},
      {'level': 4, 'name': 'متقدم', 'desc': 'يقود ويساعد الآخرين', 'color': Colors.green},
    ];

    return levels.map((l) {
      final isSelected = selected == l['level'];
      final color = l['color'] as Color;
      
      return GestureDetector(
        onTap: () => onSelect(l['level'] as int),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.15) : Colors.grey.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.grey.withOpacity(0.3),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isSelected ? color : Colors.grey,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${l['level']}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l['name'] as String,
                      style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? color : Colors.black87),
                    ),
                    Text(
                      l['desc'] as String,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: color),
            ],
          ),
        ),
      );
    }).toList();
  }

  void _confirmDelete(int evalId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف التقييم'),
        content: const Text('هل أنت متأكد من حذف هذا التقييم؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await _service.deleteEvaluation(evalId, widget.companyId);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم حذف التقييم'), backgroundColor: Colors.green),
                );
                _loadData();
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
