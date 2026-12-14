import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'config/app_config.dart';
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
            title: AppConfig.appNameAr,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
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
                  textDirection: TextDirection.rtl,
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
}
