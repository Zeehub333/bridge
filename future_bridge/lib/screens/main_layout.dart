import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../utils/constants.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_drawer.dart';
import 'home_page.dart';
import 'search_page.dart';
import 'profile_page.dart';
import 'more_page.dart';

class MainLayout extends StatefulWidget {
  final int userId;
  final String userRole;
  final String userName;
  final String? collegeName;

  const MainLayout({
    super.key,
    required this.userId,
    required this.userRole,
    required this.userName,
    this.collegeName,
  });

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      HomePage(userId: widget.userId, userRole: widget.userRole),
      SearchPage(userRole: widget.userRole),
      ProfilePage(userId: widget.userId, userName: widget.userName, userRole: widget.userRole),
      MorePage(
        userId: widget.userId, 
        userRole: widget.userRole, 
        collegeName: widget.collegeName,
        companyName: widget.userRole == 'company' ? widget.userName : null,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(userName: widget.userName, userRole: widget.userRole),
      drawer: CustomDrawer(userName: widget.userName, userRole: widget.userRole, userId: widget.userId),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: AppConstants.primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: 'بحث',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'أنا',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view),
            label: 'المزيد',
          ),
        ],
      ),
    );
  }
}
