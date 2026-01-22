import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class CollegeFeedbackPage extends StatefulWidget {
  final int collegeId;

  const CollegeFeedbackPage({super.key, required this.collegeId});

  @override
  State<CollegeFeedbackPage> createState() => _CollegeFeedbackPageState();
}

class _CollegeFeedbackPageState extends State<CollegeFeedbackPage> {
  List<Map<String, dynamic>> _reviews = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFeedback();
  }

  Future<void> _loadFeedback() async {
    setState(() => _isLoading = true);
    try {
      final conn = await DatabaseHelper.getConnection();
      final result = await conn.execute('''
        SELECT cr.*, c.company_name
        FROM curriculum_reviews cr
        LEFT JOIN companies c ON cr.company_id = c.user_id
        WHERE cr.college_id = ${widget.collegeId}
        ORDER BY cr.created_at DESC
      ''');
      _reviews = result.map((row) => row.toColumnMap()).toList();
      await conn.close();
    } catch (e) {
      debugPrint('Error loading feedback: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التغذية الراجعة'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _reviews.isEmpty
              ? _buildEmptyState()
              : _buildFeedbackList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.feedback_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'لا توجد تقييمات حالياً',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'ستظهر ملاحظات الشركات على المناهج هنا',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackList() {
    return RefreshIndicator(
      onRefresh: _loadFeedback,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _reviews.length,
        itemBuilder: (context, index) {
          final review = _reviews[index];
          return _buildFeedbackCard(review);
        },
      ),
    );
  }

  Widget _buildFeedbackCard(Map<String, dynamic> review) {
    final rating = review['rating'] ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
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
                  child: Text(
                    review['company_name'] ?? 'شركة غير محددة',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Row(
                  children: List.generate(5, (i) => Icon(
                    i < rating ? Icons.star : Icons.star_border,
                    color: i < rating ? Colors.amber : Colors.grey,
                    size: 20,
                  )),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border(
                  right: BorderSide(
                    color: AppConstants.primaryColor,
                    width: 4,
                  ),
                ),
              ),
              child: Text(
                review['recommendation'] ?? 'لا توجد ملاحظات',
                style: const TextStyle(height: 1.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatDate(review['created_at']),
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return '-';
    if (date is DateTime) return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return date.toString().split(' ')[0];
  }
}
