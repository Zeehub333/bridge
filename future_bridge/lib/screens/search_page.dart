import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../services/job_service.dart';
import '../services/course_service.dart';

class SearchPage extends StatefulWidget {
  final String userRole;

  const SearchPage({super.key, required this.userRole});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final JobService _jobService = JobService();
  final CourseService _courseService = CourseService();
  late TabController _tabController;

  List<Map<String, dynamic>> _jobResults = [];
  List<dynamic> _courseResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() {
        _jobResults = [];
        _courseResults = [];
      });
      return;
    }

    setState(() => _isSearching = true);

    final jobs = await _jobService.searchJobs(query);
    final courses = await _courseService.searchCourses(query);

    setState(() {
      _jobResults = jobs;
      _courseResults = courses;
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: TextField(
            controller: _searchController,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'ابحث عن وظائف أو مقررات...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _search('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.grey.shade100,
            ),
          ),
        ),
        TabBar(
          controller: _tabController,
          labelColor: AppConstants.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppConstants.primaryColor,
          tabs: const [
            Tab(text: 'الوظائف', icon: Icon(Icons.work)),
            Tab(text: 'المقررات', icon: Icon(Icons.school)),
          ],
        ),
        Expanded(
          child: _isSearching
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildJobResults(),
                    _buildCourseResults(),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildJobResults() {
    if (_searchController.text.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text('ابحث عن وظائف', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    if (_jobResults.isEmpty) {
      return const Center(child: Text('لا توجد نتائج'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _jobResults.length,
      itemBuilder: (context, index) {
        final job = _jobResults[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
              child: const Icon(Icons.work, color: AppConstants.primaryColor),
            ),
            title: Text(job['title'] ?? ''),
            subtitle: Text(job['company_name'] ?? ''),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              _showJobDetails(job);
            },
          ),
        );
      },
    );
  }

  Widget _buildCourseResults() {
    if (_searchController.text.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text('ابحث عن مقررات', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    if (_courseResults.isEmpty) {
      return const Center(child: Text('لا توجد نتائج'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _courseResults.length,
      itemBuilder: (context, index) {
        final course = _courseResults[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppConstants.secondaryColor,
              child: Text('${course.level}', style: const TextStyle(color: Colors.black)),
            ),
            title: Text(course.title),
            subtitle: Text(course.code),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
        );
      },
    );
  }

  void _showJobDetails(Map<String, dynamic> job) {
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
            Text(job['title'] ?? '', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(job['company_name'] ?? '', style: const TextStyle(color: Colors.grey)),
            const Divider(height: 24),
            Text(job['description'] ?? ''),
            if (job['required_major'] != null) ...[
              const SizedBox(height: 12),
              Chip(label: Text('التخصص: ${job['required_major']}')),
            ],
          ],
        ),
      ),
    );
  }
}
