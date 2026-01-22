import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/constants.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text('جسر المستقبل', style: TextStyle(fontWeight: FontWeight.bold)),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppConstants.primaryColor, AppConstants.primaryColor.withOpacity(0.7)],
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                        child: const Icon(Icons.hub, size: 60, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                // Version & Powered by
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  color: Colors.grey[100],
                  child: Column(
                    children: [
                      const Text('FutureBridge', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
                      const SizedBox(height: 8),
                      const Text('الإصدار 1.0.0', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('powered by ', style: TextStyle(color: Colors.grey)),
                          Text('Amgad', style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.primaryColor, fontSize: 16)),
                        ],
                      ),
                    ],
                  ),
                ),

                // App Description
                _buildSection(
                  'حول التطبيق',
                  Icons.info_outline,
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'جسر المستقبل هو تطبيق يربط بين الطلاب والكليات والشركات، يتيح للطلاب بناء ملفاتهم المهنية وإيجاد فرص العمل، وللكليات إدارة مقرراتها وطلابها، وللشركات البحث عن الكفاءات وتقييم المناهج. منصة متكاملة لسد الفجوة بين التعليم وسوق العمل.',
                      style: TextStyle(fontSize: 15, height: 1.6),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),

                // Who We Are
                _buildSection(
                  'من نحن',
                  Icons.people_outline,
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'نحن فريق جسر المستقبل نعمل ضمن شركة البرمجيات "أمجد". قمنا بعمل هذا التطبيق ضمن تطبيقات الحزمة التعليمية لأمجد (Amgad Education Suite) وذلك لحل الفجوة بين أصحاب العمل (الشركات) والمؤسسات التعليمية (الكليات والطلاب) وربطهم تحت واجهة واحدة، مما يتيح للطلاب إيجاد فرص عمل وللشركات إيجاد قوى عاملة متميزة.',
                      style: TextStyle(fontSize: 15, height: 1.6),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),

                // Contact Us
                _buildSection(
                  'اتصل بنا',
                  Icons.contact_mail_outlined,
                  child: Column(
                    children: [
                      _contactTile(Icons.person, 'مطور التطبيق', 'أيمن الكامل'),
                      _contactTile(Icons.phone, 'الهاتف', '778871319', onTap: () => _launchUrl('tel:778871319')),
                      _contactTile(Icons.email, 'البريد الإلكتروني', 'ayman@amgad.com', onTap: () => _launchUrl('mailto:ayman@amgad.com')),
                      _contactTile(Icons.location_on, 'العنوان', 'اليمن - صنعاء - مديرية معين - منطقة السنينة الغربية'),
                    ],
                  ),
                ),

                // Partners
                _buildSection(
                  'الشركاء',
                  Icons.handshake_outlined,
                  child: Column(
                    children: [
                      _personTile('أمجد فواز حمود', 'شريك مؤسس'),
                      _personTile('هائل محمد مرشد', 'شريك مؤسس'),
                    ],
                  ),
                ),

                // Project Team
                _buildSection(
                  'فريق المشروع',
                  Icons.groups_outlined,
                  child: Column(
                    children: [
                      _personTile('أسامة فاضل سعد علي', 'مطور'),
                      _personTile('حفظ الله الغليسي', 'مطور'),
                    ],
                  ),
                ),

                // Footer
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(30),
                  color: AppConstants.primaryColor.withOpacity(0.1),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: AppConstants.primaryColor, borderRadius: BorderRadius.circular(8)),
                            child: const Text('Amgad', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          const Text('Education Suite', style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('© ${DateTime.now().year} Amgad Software Company', style: const TextStyle(color: Colors.grey)),
                      const Text('جميع الحقوق محفوظة', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, {required Widget child}) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppConstants.primaryColor.withOpacity(0.05),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppConstants.primaryColor),
                const SizedBox(width: 12),
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _contactTile(IconData icon, String label, String value, {VoidCallback? onTap}) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
        child: Icon(icon, color: AppConstants.primaryColor, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: onTap != null ? const Icon(Icons.open_in_new, size: 18, color: Colors.grey) : null,
      onTap: onTap,
    );
  }

  Widget _personTile(String name, String role) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppConstants.secondaryColor.withOpacity(0.2),
        child: Text(name[0], style: const TextStyle(color: AppConstants.primaryColor, fontWeight: FontWeight.bold)),
      ),
      title: Text(name),
      subtitle: Text(role, style: const TextStyle(color: Colors.grey)),
    );
  }

  void _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
