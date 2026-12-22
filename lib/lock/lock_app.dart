import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'lock_screen.dart';

/// التطبيق الصغير اللي يشتغل فوق قفل الموبايل (محرّك لحاله، أخف من التطبيق).
class LockApp extends StatelessWidget {
  const LockApp({super.key, required this.settings});
  final SettingsService settings;

  static const _ch = MethodChannel('aljoodi/lock_screen');

  static Locale _locale(String code) {
    if (kMaterialSupportedLanguages.contains(code)) return Locale(code);
    return Locale(Strings.isRtl(code) ? 'ar' : 'en');
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: settings,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(font: AppTheme.fontFor(settings.language)),
          locale: _locale(settings.language),
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ar'), Locale('en')],
          builder: (context, child) => Directionality(
            textDirection: Strings.isRtl(settings.language)
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: child!,
          ),
          home: LockScreenPage(
            onClose: () => _ch.invokeMethod('close').catchError((_) {}),
            onOpenApp: () => _ch.invokeMethod('openApp').catchError((_) {}),
          ),
        ),
      ),
    );
  }
}
