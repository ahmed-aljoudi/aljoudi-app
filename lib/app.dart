import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'config/app_config.dart';
import 'l10n/strings.dart';
import 'screens/shell.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

class AljoodiApp extends StatelessWidget {
  const AljoodiApp({super.key, required this.settings});
  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: settings,
      child: Builder(
        builder: (context) {
          final s = AppScope.of(context);
          return MaterialApp(
            title: isArabicBase(s.language)
                ? AppConfig.appNameAr
                : AppConfig.appNameEn,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(font: AppTheme.fontFor(s.language)),
            locale: _materialLocale(s.language),
            supportedLocales: {
              for (final l in kLanguages) _materialLocale(l.code),
            }.toList(),
            localizationsDelegates: const [
              ...GlobalMaterialLocalizations.delegates,
              GlobalWidgetsLocalizations.delegate,
            ],
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              // حجم الخط: حجم الجهاز × اختيار المستخدم بالإعدادات
              final scale = (mq.textScaler.scale(1) * s.textScale).clamp(
                0.9,
                1.8,
              );
              return MediaQuery(
                data: mq.copyWith(textScaler: TextScaler.linear(scale)),
                child: Directionality(
                  textDirection: Strings.isRtl(s.language)
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: child!,
                ),
              );
            },
            home: const Shell(),
          );
        },
      ),
    );
  }

  /// بعض اللغات (مثل الكردية) ما عدها ترجمة جاهزة لأزرار النظام،
  /// فنستعمل العربي للغات اللي تنكتب من اليمين والإنكليزي للباقي.
  static Locale _materialLocale(String code) {
    if (kMaterialSupportedLanguages.contains(code)) return Locale(code);
    return Locale(Strings.isRtl(code) ? 'ar' : 'en');
  }
}
