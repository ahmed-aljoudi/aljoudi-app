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
            style: TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 38,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          Text(
            context.tr('about_version', {'v': AppInfo.version}),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: () => showSadaqa(context),
              icon: Icon(
                Icons.volunteer_activism_outlined,
                size: 18,
                color: AppColors.textSoft,
              ),
              label: Text(
                context.isAr
                    ? AppConfig.dedication
                    : context.tr('about_dedication'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ),
          ),
          const SizedBox(height: 8),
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

/// فقرة الصدقة الجارية: تنفتح بس إذا ضغط عليها
Future<void> showSadaqa(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 4, 28, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.volunteer_activism_outlined,
              size: 34,
              color: AppColors.accent,
            ),
            const SizedBox(height: 10),
            Text(
              ctx.tr('sadaqa_title'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              ctx.tr('sadaqa_text'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.duaFont,
                fontSize: 20,
                height: 1.8,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              ctx.tr('sadaqa_dua'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    ),
  );
}
