import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../utils/constants.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String userName;
  final String userRole;

  const CustomAppBar({super.key, required this.userName, required this.userRole});

  String _getRoleLabel() {
    switch (userRole) {
      case 'student':
        return 'طالب';
      case 'college':
        return 'كلية';
      case 'company':
        return 'شركة';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppConstants.primaryColor,
      title: Row(
        children: [
          const Icon(FontAwesomeIcons.bridge, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('FutureBridge', style: TextStyle(color: Colors.white, fontSize: 16)),
              Text(_getRoleLabel(), style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Stack(
            children: [
              const Icon(Icons.notifications, color: Colors.white),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                  child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 10), textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
          onPressed: () {
            _showNotificationsSheet(context);
          },
        ),
      ],
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  void _showNotificationsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('الإشعارات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppConstants.secondaryColor,
                child: Icon(Icons.work, color: Colors.black),
              ),
              title: const Text('فرصة عمل جديدة'),
              subtitle: const Text('شركة التقنية تبحث عن مطور Flutter'),
              trailing: const Text('منذ 2س', style: TextStyle(color: Colors.grey)),
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: AppConstants.primaryColor.withOpacity(0.2),
                child: const Icon(Icons.school, color: AppConstants.primaryColor),
              ),
              title: const Text('تحديث المقررات'),
              subtitle: const Text('تم تحديث خطة المستوى الرابع'),
              trailing: const Text('منذ 5س', style: TextStyle(color: Colors.grey)),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.green,
                child: Icon(Icons.check, color: Colors.white),
              ),
              title: const Text('تم قبول طلبك'),
              subtitle: const Text('تهانينا! تم قبولك في برنامج التدريب'),
              trailing: const Text('أمس', style: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
