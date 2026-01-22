import 'package:flutter/material.dart';

class StudentCoursesPage extends StatelessWidget {
  final int studentId;

  const StudentCoursesPage({super.key, required this.studentId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دوراتي')),
      body: const Center(child: Text('صفحة الدورات (قيد التطوير)')),
    );
  }
}
