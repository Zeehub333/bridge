import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../screens/login_screen.dart';
import 'shared_drawer.dart';
// Student screens
import '../screens/student/cv_builder_page.dart';
import '../screens/student/student_courses_page.dart';
import '../screens/student/job_applications_page.dart';
// College screens
import '../screens/college/student_management_page.dart';
import '../screens/college/manage_courses_page.dart';
import '../screens/college/college_job_market_page.dart';
import '../screens/college/college_reports_page.dart';
// Company screens
import '../screens/company/jobs_management_page.dart';
import '../screens/company/applicants_page.dart';
import '../screens/company/student_search_page.dart';
import '../screens/company/inbox_page.dart';

class CustomDrawer extends StatelessWidget {
  final String userName;
  final String userRole;
  final int? userId; // Added userId for role screens

  const CustomDrawer({
    super.key, 
    required this.userName, 
    required this.userRole,
    this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return SharedDrawer(
      userName: userName,
      userRole: userRole,
      userEmail: '$userName@futurebridge.com', // Placeholder or pass real email if available
      onLogout: () {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
      },
      additionalItems: _getRoleItems(context),
    );
  }

  List<DrawerMenuItem> _getRoleItems(BuildContext context) {
    final id = userId ?? 0;
    
    switch (userRole) {
      case 'student':
        return [
          DrawerMenuItem(
            icon: Icons.description,
            title: 'السيرة الذاتية',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CVBuilderPage(studentId: id))),
          ),
          DrawerMenuItem(
            icon: Icons.school,
            title: 'دوراتي',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentCoursesPage(studentId: id))),
          ),
          DrawerMenuItem(
            icon: Icons.work_history,
            title: 'طلباتي',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => JobApplicationsPage(studentId: id))),
          ),
        ];

      case 'college':
        return [
          DrawerMenuItem(
            icon: Icons.people,
            title: 'إدارة الطلاب',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentManagementPage(collegeName: userName))),
          ),
          DrawerMenuItem(
            icon: Icons.menu_book,
            title: 'إدارة المقررات',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManageCoursesPage(collegeId: id))),
          ),
          DrawerMenuItem(
            icon: Icons.trending_up,
            title: 'سوق العمل',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CollegeJobMarketPage(collegeId: id))),
          ),
          DrawerMenuItem(
            icon: Icons.bar_chart,
            title: 'التقارير',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CollegeReportsPage(collegeId: id, collegeName: userName))),
          ),
        ];

      case 'company':
        return [
          DrawerMenuItem(
            icon: Icons.work,
            title: 'إدارة الفرص',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => JobsManagementPage(companyId: id, companyName: userName))),
          ),
          DrawerMenuItem(
            icon: Icons.people_alt,
            title: 'المتقدمين',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ApplicantsPage(companyId: id, companyName: userName))),
          ),
          DrawerMenuItem(
            icon: Icons.search,
            title: 'بحث عن كفاءات',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentSearchPage(companyId: id, companyName: userName))),
          ),
          DrawerMenuItem(
            icon: Icons.mail,
            title: 'البريد الوارد',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CompanyInboxPage(companyId: id, companyName: userName))),
          ),
        ];

      default:
        return [];
    }
  }
}
