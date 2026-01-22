import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/skill_service.dart';

class SkillsPage extends StatefulWidget {
  final int studentId;

  const SkillsPage({super.key, required this.studentId});

  @override
  State<SkillsPage> createState() => _SkillsPageState();
}

class _SkillsPageState extends State<SkillsPage> {
  final SkillService _skillService = SkillService();
  List<Map<String, dynamic>> _skills = [];
  List<Map<String, dynamic>> _allSkills = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSkills();
  }

  Future<void> _loadSkills() async {
    setState(() => _isLoading = true);
    final skills = await _skillService.getStudentSkills(widget.studentId);
    final allSkills = await _skillService.getAllSkills();
    setState(() {
      _skills = skills;
      _allSkills = allSkills;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مهاراتي'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _skills.isEmpty
              ? _buildEmptyState()
              : _buildSkillsList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSkillDialog,
        backgroundColor: AppConstants.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('إضافة مهارة', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.star_border, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text('لم تضف أي مهارات بعد', style: TextStyle(fontSize: 18, color: Colors.grey)),
          const SizedBox(height: 8),
          const Text('اضغط على زر الإضافة لبدء إضافة مهاراتك', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildSkillsList() {
    return RefreshIndicator(
      onRefresh: _loadSkills,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _skills.length,
        itemBuilder: (context, index) {
          final skill = _skills[index];
          final proficiency = skill['proficiency'] ?? 0;

          return Dismissible(
            key: Key('${skill['id']}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 20),
              color: Colors.red,
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            onDismissed: (direction) async {
              await _skillService.deleteStudentSkill(widget.studentId, skill['id']);
              _loadSkills();
            },
            child: Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              skill['name'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getColorForProficiency(proficiency),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$proficiency%',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: proficiency / 100,
                        backgroundColor: Colors.grey[200],
                        color: _getColorForProficiency(proficiency),
                        minHeight: 10,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getProficiencyLabel(proficiency),
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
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

  Color _getColorForProficiency(int proficiency) {
    if (proficiency >= 80) return Colors.green;
    if (proficiency >= 60) return Colors.blue;
    if (proficiency >= 40) return Colors.orange;
    return Colors.red;
  }

  String _getProficiencyLabel(int proficiency) {
    if (proficiency >= 80) return 'متقدم';
    if (proficiency >= 60) return 'متوسط متقدم';
    if (proficiency >= 40) return 'متوسط';
    return 'مبتدئ';
  }

  void _showAddSkillDialog() {
    String? selectedSkillName;
    int proficiency = 50;
    final newSkillController = TextEditingController();
    bool isNewSkill = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('إضافة مهارة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: const Text('مهارة جديدة'),
                  value: isNewSkill,
                  onChanged: (val) {
                    setDialogState(() => isNewSkill = val);
                  },
                ),
                const SizedBox(height: 12),
                if (isNewSkill)
                  TextField(
                    controller: newSkillController,
                    decoration: const InputDecoration(
                      labelText: 'اسم المهارة',
                      border: OutlineInputBorder(),
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    value: selectedSkillName,
                    decoration: const InputDecoration(
                      labelText: 'اختر مهارة',
                      border: OutlineInputBorder(),
                    ),
                    items: _allSkills
                        .map((s) => DropdownMenuItem(
                              value: s['name'] as String,
                              child: Text(s['name'] as String),
                            ))
                        .toList(),
                    onChanged: (val) {
                      setDialogState(() => selectedSkillName = val);
                    },
                  ),
                const SizedBox(height: 20),
                Text('نسبة الإتقان: $proficiency%'),
                Slider(
                  value: proficiency.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  label: '$proficiency%',
                  onChanged: (val) {
                    setDialogState(() => proficiency = val.toInt());
                  },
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
                String skillName = isNewSkill ? newSkillController.text : (selectedSkillName ?? '');
                if (skillName.isEmpty) return;

                if (isNewSkill) {
                  await _skillService.addSkill(skillName);
                }

                // Find skill ID
                final allSkills = await _skillService.getAllSkills();
                final skill = allSkills.firstWhere((s) => s['name'] == skillName, orElse: () => {});
                if (skill.isNotEmpty) {
                  await _skillService.addStudentSkill(widget.studentId, skill['id'], proficiency);
                }

                if (mounted) {
                  Navigator.pop(context);
                  _loadSkills();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تمت إضافة المهارة بنجاح'), backgroundColor: Colors.green),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
              child: const Text('إضافة', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
