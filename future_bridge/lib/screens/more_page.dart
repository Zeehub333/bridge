import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'student/academic_journey_page.dart';
import 'student/skills_page.dart';
import 'student/experience_page.dart';
import 'student/cv_builder_page.dart';
import 'student/projects_page.dart';
import 'college/manage_courses_page.dart';
import 'college/student_management_page.dart';
import 'college/learning_outcomes_page.dart';
import 'college/college_feedback_page.dart';
import 'college/college_notifications_page.dart';
import 'college/college_job_market_page.dart';
import 'college/college_reports_page.dart';
import 'company/job_market_page.dart';
import 'company/evaluate_students_page.dart';
import 'company/evaluate_colleges_page.dart';
import 'company/company_reports_page.dart';
import 'company/inbox_page.dart';
import 'company/skill_evaluation_page.dart';
import '../utils/constants.dart';


class MorePage extends StatelessWidget {
  final int userId;
  final String userRole;
  final String? collegeName;
  final String? companyName;

  const MorePage({
    super.key, 
    required this.userId, 
    required this.userRole,
    this.collegeName,
    this.companyName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        children: _buildModules(context),
      ),
    );
  }

  List<Widget> _buildModules(BuildContext context) {
    List<Widget> modules = [];

    if (userRole == 'student') {
      modules.addAll([
        _buildModuleCard(
          context,
          'رحلتي الدراسية',
          FontAwesomeIcons.graduationCap,
          Colors.blue,
          AcademicJourneyPage(studentId: userId),
        ),
        _buildModuleCard(
          context,
          'المهارات',
          FontAwesomeIcons.star,
          Colors.orange,
          SkillsPage(studentId: userId),
        ),
        _buildModuleCard(
          context,
          'مشاريعي',
          FontAwesomeIcons.diagramProject,
          Colors.purple,
          ProjectsPage(studentId: userId),
        ),
        _buildModuleCard(
          context,
          'الخبرات',
          FontAwesomeIcons.briefcase,
          Colors.green,
          ExperiencePage(studentId: userId),
        ),
        _buildModuleCard(
          context,
          'السيرة الذاتية',
          FontAwesomeIcons.filePdf,
          Colors.red,
          CVBuilderPage(studentId: userId),
        ),
      ]);
    } else if (userRole == 'college') {
      modules.addAll([
        _buildModuleCard(
          context,
          'إدارة المقررات',
          FontAwesomeIcons.book,
          Colors.purple,
          ManageCoursesPage(collegeId: userId),
        ),
        _buildModuleCard(
          context,
          'إدارة الطلاب',
          FontAwesomeIcons.users,
          Colors.teal,
          StudentManagementPage(collegeName: collegeName ?? ''),
        ),
        _buildModuleCard(
          context,
          'مخرجات التعلم',
          FontAwesomeIcons.listCheck,
          Colors.indigo,
          LearningOutcomesPage(collegeId: userId),
        ),
        _buildModuleCard(
          context,
          'سوق العمل',
          FontAwesomeIcons.briefcase,
          Colors.blue,
          CollegeJobMarketPage(collegeId: userId),
        ),
        _buildModuleCard(
          context,
          'التنبيهات',
          FontAwesomeIcons.bell,
          Colors.amber,
          CollegeNotificationsPage(collegeId: userId),
        ),
        _buildModuleCard(
          context,
          'التغذية الراجعة',
          FontAwesomeIcons.comments,
          Colors.orange,
          CollegeFeedbackPage(collegeId: userId),
        ),
        _buildModuleCard(
          context,
          'التقارير',
          FontAwesomeIcons.chartBar,
          Colors.cyan,
          CollegeReportsPage(collegeId: userId, collegeName: collegeName ?? ''),
        ),
      ]);
    } else if (userRole == 'company') {
      modules.addAll([
        _buildModuleCard(
          context,
          'صندوق الوارد',
          Icons.mail,
          Colors.indigo,
          CompanyInboxPage(companyId: userId, companyName: companyName ?? 'الشركة'),
        ),
        _buildModuleCard(
          context,
          'سوق العمل',
          FontAwesomeIcons.briefcase,
          Colors.blue,
          JobMarketManagementPage(companyId: userId),
        ),
        _buildModuleCard(
          context,
          'تقييم الطلاب',
          FontAwesomeIcons.userCheck,
          Colors.green,
          EvaluateStudentsPage(companyId: userId),
        ),
        _buildModuleCard(
          context,
          'تقييم المهارات',
          FontAwesomeIcons.clipboardCheck,
          Colors.teal,
          SkillEvaluationPage(companyId: userId),
        ),
        _buildModuleCard(
          context,
          'تقييم الكليات',
          FontAwesomeIcons.building,
          Colors.orange,
          EvaluateCollegesPage(companyId: userId),
        ),
        _buildModuleCard(
          context,
          'التقارير',
          FontAwesomeIcons.chartBar,
          Colors.purple,
          CompanyReportsPage(companyId: userId),
        ),
      ]);
    }

    return modules;
  }

  Widget _buildModuleCard(BuildContext context, String title, IconData icon, Color color, Widget page) {
    return InkWell(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => page));
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppConstants.defaultRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
