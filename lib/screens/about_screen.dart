import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';
import '../services/app_info.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// عن التطبيق + سياسة الخصوصية + المصادر والتراخيص
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appName = context.isAr ? AppConfig.appNameAr : AppConfig.appNameEn;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('about_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 110,
                height: 110,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            appName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 38,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          Text(
            context.tr('about_version', {'v': AppInfo.version}),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.accentSoft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                context.isAr
                    ? AppConfig.dedication
                    : context.tr('about_dedication'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.duaFont,
                  fontSize: 21,
                  height: 1.7,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          SectionTitle(context.tr('about_privacy'), icon: Icons.privacy_tip),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                context.tr('about_privacy_text'),
                style: const TextStyle(fontSize: 17, height: 1.7),
              ),
            ),
          ),
          if (!AppConfig.isPlaceholder(AppConfig.privacyPolicyUrl))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: OutlinedButton.icon(
                onPressed: () =>
                    ShareService.openUrl(AppConfig.privacyPolicyUrl),
                icon: const Icon(Icons.open_in_new),
                label: Text(context.tr('about_privacy_full')),
              ),
            ),
          SectionTitle(context.tr('about_sources'), icon: Icons.menu_book),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                context.tr('about_sources_text'),
                style: const TextStyle(fontSize: 16, height: 1.7),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: OutlinedButton.icon(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: appName,
                applicationVersion: AppInfo.version,
              ),
              icon: const Icon(Icons.description),
              label: Text(context.tr('about_licenses')),
            ),
          ),
        ],
      ),
    );
  }
}
