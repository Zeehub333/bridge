import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../services/database_helper.dart';

class GlobalSearchWidget extends StatefulWidget {
  final Function(String, String, dynamic)? onResultSelected;

  const GlobalSearchWidget({super.key, this.onResultSelected});

  @override
  State<GlobalSearchWidget> createState() => _GlobalSearchWidgetState();
}

class _GlobalSearchWidgetState extends State<GlobalSearchWidget> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  final DatabaseHelper _db = DatabaseHelper();
  
  List<SearchResult> _results = [];
  bool _isLoading = false;
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _showResults = _focusNode.hasFocus && _results.isNotEmpty);
    });
  }

  Future<void> _search(String query) async {
    if (query.length < 2) {
      setState(() => _results = []);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final results = <SearchResult>[];

      // Search students
      final students = await _db.query(
        "SELECT id, full_name, 'student' as type FROM users WHERE role = 'student' AND full_name ILIKE @query LIMIT 5",
        params: {'query': '%$query%'},
      );
      for (var s in students) {
        final m = s.toColumnMap();
        results.add(SearchResult(
          id: m['id'],
          title: m['full_name'] ?? '',
          subtitle: 'طالب',
          type: 'student',
          icon: Icons.school,
          color: Colors.blue,
        ));
      }

      // Search companies
      final companies = await _db.query(
        "SELECT id, full_name, 'company' as type FROM users WHERE role = 'company' AND full_name ILIKE @query LIMIT 5",
        params: {'query': '%$query%'},
      );
      for (var c in companies) {
        final m = c.toColumnMap();
        results.add(SearchResult(
          id: m['id'],
          title: m['full_name'] ?? '',
          subtitle: 'شركة',
          type: 'company',
          icon: Icons.business,
          color: Colors.green,
        ));
      }

      // Search colleges
      final colleges = await _db.query(
        "SELECT id, full_name, 'college' as type FROM users WHERE role = 'college' AND full_name ILIKE @query LIMIT 5",
        params: {'query': '%$query%'},
      );
      for (var c in colleges) {
        final m = c.toColumnMap();
        results.add(SearchResult(
          id: m['id'],
          title: m['full_name'] ?? '',
          subtitle: 'كلية',
          type: 'college',
          icon: Icons.account_balance,
          color: Colors.purple,
        ));
      }

      // Search jobs
      final jobs = await _db.query(
        "SELECT id, title, 'job' as type FROM job_opportunities WHERE title ILIKE @query LIMIT 5",
        params: {'query': '%$query%'},
      );
      for (var j in jobs) {
        final m = j.toColumnMap();
        results.add(SearchResult(
          id: m['id'],
          title: m['title'] ?? '',
          subtitle: 'فرصة وظيفية',
          type: 'job',
          icon: Icons.work,
          color: Colors.orange,
        ));
      }

      // Search courses
      final courses = await _db.query(
        "SELECT id, title, 'course' as type FROM courses WHERE title ILIKE @query LIMIT 5",
        params: {'query': '%$query%'},
      );
      for (var c in courses) {
        final m = c.toColumnMap();
        results.add(SearchResult(
          id: m['id'],
          title: m['title'] ?? '',
          subtitle: 'مقرر دراسي',
          type: 'course',
          icon: Icons.menu_book,
          color: Colors.teal,
        ));
      }

      // Search skills
      final skills = await _db.query(
        "SELECT id, name, 'skill' as type FROM skills WHERE name ILIKE @query LIMIT 5",
        params: {'query': '%$query%'},
      );
      for (var s in skills) {
        final m = s.toColumnMap();
        results.add(SearchResult(
          id: m['id'],
          title: m['name'] ?? '',
          subtitle: 'مهارة',
          type: 'skill',
          icon: Icons.psychology,
          color: Colors.pink,
        ));
      }

      setState(() {
        _results = results;
        _showResults = results.isNotEmpty && _focusNode.hasFocus;
      });
    } catch (e) {
      debugPrint('Search error: $e');
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
          ),
          child: TextField(
            controller: _searchController,
            focusNode: _focusNode,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'بحث عن طلاب، شركات، فرص، مقررات...',
              prefixIcon: const Icon(Icons.search, color: AppConstants.primaryColor),
              suffixIcon: _isLoading
                  ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                  : _searchController.text.isNotEmpty
                      ? IconButton(icon: const Icon(Icons.clear), onPressed: () {
                          _searchController.clear();
                          setState(() => _results = []);
                        })
                      : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
        ),
        if (_showResults)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 300),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _results.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final result = _results[i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: result.color.withOpacity(0.1),
                    child: Icon(result.icon, color: result.color, size: 20),
                  ),
                  title: Text(result.title),
                  subtitle: Text(result.subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  onTap: () {
                    _focusNode.unfocus();
                    widget.onResultSelected?.call(result.type, result.title, result.id);
                  },
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}

class SearchResult {
  final dynamic id;
  final String title;
  final String subtitle;
  final String type;
  final IconData icon;
  final Color color;

  SearchResult({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.icon,
    required this.color,
  });
}

// Search Dialog for quick access
void showGlobalSearchDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.search, color: AppConstants.primaryColor),
                const SizedBox(width: 8),
                const Text('البحث الذكي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const SizedBox(height: 16),
            GlobalSearchWidget(
              onResultSelected: (type, title, id) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم اختيار: $title ($type)')),
                );
              },
            ),
            const SizedBox(height: 16),
            const Text(
              'ابحث عن الطلاب، الشركات، الكليات، الفرص الوظيفية، المقررات، أو المهارات',
              style: TextStyle(color: Colors.grey, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
