import 'package:flutter/material.dart';

class JobApplicationsPage extends StatelessWidget {
  final int studentId;

  const JobApplicationsPage({super.key, required this.studentId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلباتي')),
      body: const Center(child: Text('صفحة الطلبات (قيد التطوير)')),
    );
  }
}
