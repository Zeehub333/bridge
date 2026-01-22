import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Localization service that loads translations from shared JSON files
class AppLocalizations {
  final Locale locale;
  static Map<String, Map<String, dynamic>> _translations = {};
  static bool _isLoaded = false;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = 
      _AppLocalizationsDelegate();

  /// Load translations from shared JSON files
  static Future<void> loadTranslations() async {
    if (_isLoaded) return;
    
    for (final lang in ['ar', 'en']) {
      try {
        // Try loading from parent locales folder (shared with Flask)
        final jsonString = await rootBundle.loadString('../locales/$lang.json');
        _translations[lang] = json.decode(jsonString) as Map<String, dynamic>;
      } catch (e) {
        debugPrint('Could not load $lang.json: $e');
        // Fallback to hardcoded translations
        _translations[lang] = _fallbackTranslations[lang] ?? {};
      }
    }
    _isLoaded = true;
  }

  /// Get translation using dot notation (e.g., 'common.save')
  String t(String key, [String? defaultValue]) {
    final keys = key.split('.');
    dynamic value = _translations[locale.languageCode] ?? 
                    _translations['ar'] ?? {};
    
    for (final k in keys) {
      if (value is Map<String, dynamic> && value.containsKey(k)) {
        value = value[k];
      } else {
        return defaultValue ?? key;
      }
    }
    
    return value?.toString() ?? defaultValue ?? key;
  }

  /// Legacy get method for backward compatibility
  String get(String key) {
    // First try dot notation for new keys
    if (key.contains('.')) {
      return t(key);
    }
    // Fall back to flat key lookup for legacy code
    return _translations[locale.languageCode]?[key]?.toString() ??
           _fallbackTranslations[locale.languageCode]?[key] ?? 
           _fallbackTranslations['en']?[key] ?? key;
  }

  static List<Locale> get supportedLocales => [
    const Locale('ar', ''),
    const Locale('en', ''),
  ];

  static Map<String, String> get languageNames => {
    'ar': 'العربية',
    'en': 'English',
  };

  // Fallback translations in case JSON loading fails
  static final Map<String, Map<String, String>> _fallbackTranslations = {
    'ar': {
      'app_name': 'جسر المستقبل',
      'search': 'بحث...',
      'settings': 'الإعدادات',
      'language': 'اللغة',
      'about': 'حول التطبيق',
      'privacy': 'سياسة الخصوصية',
      'help': 'الدعم ودليل الاستخدام',
      'who_we_are': 'من نحن',
      'contact_us': 'اتصل بنا',
      'partners': 'الشركاء',
      'team': 'فريق المشروع',
      'home': 'الرئيسية',
      'profile': 'الملف الشخصي',
      'notifications': 'الإشعارات',
      'logout': 'تسجيل الخروج',
      'dark_mode': 'الوضع الليلي',
      'version': 'الإصدار',
      'powered_by': 'من تطوير',
    },
    'en': {
      'app_name': 'FutureBridge',
      'search': 'Search...',
      'settings': 'Settings',
      'language': 'Language',
      'about': 'About App',
      'privacy': 'Privacy Policy',
      'help': 'Support & Guide',
      'who_we_are': 'Who We Are',
      'contact_us': 'Contact Us',
      'partners': 'Partners',
      'team': 'Project Team',
      'home': 'Home',
      'profile': 'Profile',
      'notifications': 'Notifications',
      'logout': 'Logout',
      'dark_mode': 'Dark Mode',
      'version': 'Version',
      'powered_by': 'Powered by',
    },
  };
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['ar', 'en'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    await AppLocalizations.loadTranslations();
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

/// Extension for easy access to translations in widgets
extension LocalizationContext on BuildContext {
  AppLocalizations? get l10n => AppLocalizations.of(this);
  String t(String key, [String? defaultValue]) => 
      AppLocalizations.of(this)?.t(key, defaultValue) ?? defaultValue ?? key;
}
