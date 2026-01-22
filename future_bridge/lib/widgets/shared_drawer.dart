import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../screens/settings_page.dart';
import '../screens/about_page.dart';
import '../widgets/global_search.dart';

class SharedDrawer extends StatelessWidget {
  final String userName;
  final String userEmail;
  final String userRole;
  final VoidCallback onLogout;
  final List<DrawerMenuItem>? additionalItems;

  const SharedDrawer({
    super.key,
    required this.userName,
    required this.userEmail,
    required this.userRole,
    required this.onLogout,
    this.additionalItems,
  });

  String get _roleLabel {
    switch (userRole) {
      case 'student': return 'طالب';
      case 'college': return 'كلية';
      case 'company': return 'شركة';
      default: return userRole;
    }
  }

  IconData get _roleIcon {
    switch (userRole) {
      case 'student': return Icons.school;
      case 'college': return Icons.account_balance;
      case 'company': return Icons.business;
      default: return Icons.person;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          // Header
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppConstants.primaryColor, AppConstants.primaryColor.withOpacity(0.8)],
              ),
            ),
            accountName: Text(userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            accountEmail: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(userEmail, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_roleIcon, size: 12, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(_roleLabel, style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                style: const TextStyle(fontSize: 32, color: AppConstants.primaryColor, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          // Scrollable Menu Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Search Button
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.search, color: AppConstants.primaryColor),
                  ),
                  title: const Text('البحث الذكي'),
                  subtitle: const Text('ابحث في كل شيء', style: TextStyle(fontSize: 12)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('Ctrl+K', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    showGlobalSearchDialog(context);
                  },
                ),

                const Divider(),

                // Additional menu items
                if (additionalItems != null)
                  ...additionalItems!.map((item) => ListTile(
                    leading: Icon(item.icon, color: item.color ?? AppConstants.primaryColor),
                    title: Text(item.title),
                    onTap: () {
                      Navigator.pop(context);
                      item.onTap();
                    },
                  )),

                if (additionalItems != null && additionalItems!.isNotEmpty)
                  const Divider(),

                // Common items
                ListTile(
                  leading: const Icon(Icons.settings, color: Colors.grey),
                  title: const Text('الإعدادات'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()));
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.help_outline, color: Colors.grey),
                  title: const Text('الدعم ودليل الاستخدام'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpPage()));
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: Colors.grey),
                  title: const Text('سياسة الخصوصية'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()));
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.info_outline, color: Colors.grey),
                  title: const Text('حول التطبيق'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutPage()));
                  },
                ),
              ],
            ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Column(
              children: [
                // Logout button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onLogout();
                    },
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.all(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Powered by
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('powered by ', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                    Text('Amgad', style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.primaryColor, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('الإصدار 1.0.0', style: TextStyle(color: Colors.grey[400], fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DrawerMenuItem {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  DrawerMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });
}
