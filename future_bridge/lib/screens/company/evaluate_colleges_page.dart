import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class EvaluateCollegesPage extends StatefulWidget {
  final int companyId;

  const EvaluateCollegesPage({super.key, required this.companyId});

  @override
  State<EvaluateCollegesPage> createState() => _EvaluateCollegesPageState();
}

class _EvaluateCollegesPageState extends State<EvaluateCollegesPage> {
  List<Map<String, dynamic>> _colleges = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadColleges();
  }

  Future<void> _loadColleges() async {
    setState(() => _isLoading = true);
    try {
      final conn = await DatabaseHelper.getConnection();
      final result = await conn.execute('''
        SELECT c.*, u.email FROM colleges c
        JOIN users u ON c.user_id = u.id
        ORDER BY c.college_name
      ''');
      _colleges = result.map((row) => row.toColumnMap()).toList();
      await conn.close();
    } catch (e) {
      debugPrint('Error loading colleges: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقييم الكليات'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _colleges.isEmpty
              ? _buildEmptyState()
              : _buildCollegesList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'لا توجد كليات مسجلة',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildCollegesList() {
    return RefreshIndicator(
      onRefresh: _loadColleges,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _colleges.length,
        itemBuilder: (context, index) {
          final college = _colleges[index];
          return _buildCollegeCard(college);
        },
      ),
    );
  }

  Widget _buildCollegeCard(Map<String, dynamic> college) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showFeedbackDialog(college),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.indigo.withOpacity(0.1),
                child: const Icon(Icons.school, color: Colors.indigo, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      college['college_name'] ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      college['university_name'] ?? '',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showFeedbackDialog(college),
                icon: const Icon(Icons.rate_review, size: 18),
                label: const Text('تقييم'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFeedbackDialog(Map<String, dynamic> college) {
    int rating = 3;
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('تقييم ${college['college_name']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('التقييم:'),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) => IconButton(
                    onPressed: () => setDialogState(() => rating = i + 1),
                    icon: Icon(
                      i < rating ? Icons.star : Icons.star_border,
                      color: i < rating ? Colors.amber : Colors.grey,
                      size: 32,
                    ),
                  )),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'ملاحظات على المناهج',
                    hintText: 'اكتب اقتراحاتك لتحسين المناهج...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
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
              onPressed: () {
                _submitFeedback(college['user_id'], rating, controller.text);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('إرسال'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitFeedback(int collegeId, int rating, String recommendation) async {
    try {
      final conn = await DatabaseHelper.getConnection();
      await conn.execute('''
        INSERT INTO curriculum_reviews (company_id, college_id, rating, recommendation)
        VALUES (${widget.companyId}, $collegeId, $rating, \$1)
      ''', parameters: [recommendation]);
      await conn.close();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال التقييم بنجاح'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint('Error submitting feedback: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
