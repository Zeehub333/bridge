import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/constants.dart';
import '../providers/theme_provider.dart';
import 'about_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _currentLocale = 'ar';

  final Map<String, String> _languages = {
    'ar': 'العربية',
    'en': 'English',
    'ru': 'Русский',
    'es': 'Español',
    'zh': '中文',
    'id': 'Bahasa Indonesia',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        children: [
          // Language Section
          _buildSectionHeader('اللغة', Icons.language),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: _languages.entries.map((e) => RadioListTile<String>(
                title: Text(e.value),
                value: e.key,
                groupValue: _currentLocale,
                onChanged: (v) => _changeLanguage(v!),
                activeColor: AppConstants.primaryColor,
                secondary: Text(_getFlag(e.key), style: const TextStyle(fontSize: 24)),
              )).toList(),
            ),
          ),

          // Appearance Section
          _buildSectionHeader('المظهر', Icons.palette),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Consumer<ThemeProvider>(
              builder: (context, themeProvider, _) => SwitchListTile(
                title: const Text('الوضع الليلي'),
                subtitle: Text(themeProvider.isDarkMode ? 'مفعل' : 'معطل'),
                value: themeProvider.isDarkMode,
                onChanged: (_) => themeProvider.toggleTheme(),
                secondary: Icon(
                  themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                  color: AppConstants.primaryColor,
                ),
                activeColor: AppConstants.primaryColor,
              ),
            ),
          ),

          // Support Section
          _buildSectionHeader('الدعم', Icons.support_agent),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.help_outline, color: AppConstants.primaryColor),
                  title: const Text('دليل الاستخدام'),
                  subtitle: const Text('تعلم كيفية استخدام التطبيق'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpPage())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: AppConstants.primaryColor),
                  title: const Text('سياسة الخصوصية'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyPage())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline, color: AppConstants.primaryColor),
                  title: const Text('حول التطبيق'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutPage())),
                ),
              ],
            ),
          ),

          // App Info
          Container(
            padding: const EdgeInsets.all(30),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.hub, size: 50, color: AppConstants.primaryColor),
                ),
                const SizedBox(height: 12),
                const Text('جسر المستقبل', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const Text('الإصدار 1.0.0', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('powered by ', style: TextStyle(color: Colors.grey)),
                    Text('Amgad', style: TextStyle(fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
        ],
      ),
    );
  }

  String _getFlag(String code) {
    switch (code) {
      case 'ar': return '🇸🇦';
      case 'en': return '🇺🇸';
      case 'ru': return '🇷🇺';
      case 'es': return '🇪🇸';
      case 'zh': return '🇨🇳';
      case 'id': return '🇮🇩';
      default: return '🌐';
    }
  }

  void _changeLanguage(String locale) {
    setState(() => _currentLocale = locale);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم تغيير اللغة إلى ${_languages[locale]}'),
        backgroundColor: Colors.green,
      ),
    );
  }
}

// Help Page
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('دليل الاستخدام'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _helpSection(
            'للطلاب',
            Icons.school,
            [
              'قم بإنشاء ملفك الشخصي وأضف مهاراتك وخبراتك',
              'ابحث عن الفرص الوظيفية المناسبة لتخصصك',
              'قدم على الوظائف مباشرة من التطبيق',
              'تابع حالة طلباتك والتقييمات',
              'أنشئ سيرتك الذاتية الرقمية',
            ],
          ),
          _helpSection(
            'للكليات',
            Icons.business,
            [
              'أدر مقرراتك ومخرجات التعليم',
              'تابع طلابك وملفاتهم الأكاديمية',
              'اطلع على تغذية الشركات حول المناهج',
              'راقب إحصائيات سوق العمل',
              'أرسل تنبيهات للطلاب والشركات',
            ],
          ),
          _helpSection(
            'للشركات',
            Icons.corporate_fare,
            [
              'انشر فرصك الوظيفية والتدريبية',
              'ابحث عن الطلاب حسب المهارات والتخصص',
              'قيّم الطلاب والمناهج الدراسية',
              'تواصل مع المرشحين المناسبين',
              'أنشئ تقارير عن نشاطاتك',
            ],
          ),
          const SizedBox(height: 20),
          Card(
            color: AppConstants.primaryColor.withOpacity(0.1),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.support_agent, size: 40, color: AppConstants.primaryColor),
                  SizedBox(height: 8),
                  Text('هل تحتاج مساعدة إضافية؟', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('تواصل معنا: ayman@amgad.com', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _helpSection(String title, IconData icon, List<String> items) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
              child: Icon(icon, color: AppConstants.primaryColor),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle, size: 20, color: Colors.green),
                    const SizedBox(width: 12),
                    Expanded(child: Text(item)),
                  ],
                ),
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// Privacy Policy Page
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سياسة الخصوصية'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _policySection('جمع البيانات', 'نجمع المعلومات التي تقدمها طوعاً عند التسجيل، بما في ذلك الاسم والبريد الإلكتروني ومعلوماتك الأكاديمية والمهنية.'),
          _policySection('استخدام البيانات', 'نستخدم بياناتك لتقديم خدماتنا، ربطك بالفرص الوظيفية المناسبة، وتحسين تجربة المستخدم.'),
          _policySection('مشاركة البيانات', 'قد نشارك ملفك المهني مع الشركات المسجلة عند تقديمك على فرصة وظيفية. لن نبيع بياناتك لأطراف ثالثة.'),
          _policySection('أمان البيانات', 'نستخدم تقنيات التشفير والحماية لتأمين بياناتك. ومع ذلك، لا يوجد نظام آمن بنسبة 100%.'),
          _policySection('حقوقك', 'يحق لك طلب تعديل أو حذف بياناتك في أي وقت من خلال التواصل معنا.'),
          _policySection('التحديثات', 'قد نحدث هذه السياسة من وقت لآخر. سنخطرك بأي تغييرات جوهرية.'),
          const SizedBox(height: 20),
          Card(
            color: Colors.grey[100],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('آخر تحديث: يناير 2026', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  const Text('للاستفسارات: ayman@amgad.com', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _policySection(String title, String content) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppConstants.primaryColor)),
            const SizedBox(height: 8),
            Text(content, style: const TextStyle(height: 1.5)),
          ],
        ),
      ),
    );
  }
}
