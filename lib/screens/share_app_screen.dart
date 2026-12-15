import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// صفحة "شارك التطبيق" حتى الناس تنشره صدقة جارية
class ShareAppScreen extends StatelessWidget {
  const ShareAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('share_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 52,
              backgroundColor: AppColors.primary,
              child: Icon(
                Icons.volunteer_activism,
                color: AppColors.accent,
                size: 56,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('share_heading'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          const GoldDivider(),
          const SizedBox(height: 12),
          const Text(
            'قال رسول الله ﷺ: «مَنْ دَلَّ عَلَى خَيْرٍ فَلَهُ مِثْلُ أَجْرِ فَاعِلِهِ»',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 22,
              height: 1.8,
            ),
          ),
          if (!context.isAr)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                context.tr('share_hadith_meaning'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, height: 1.6),
              ),
            ),
          Text(
            context.tr('share_hadith_source'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.textSoft),
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 8),
          Text(
            context.tr('share_reward_note'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, height: 1.6),
          ),
          const SizedBox(height: 20),
          Builder(
            builder: (btnCtx) => FilledButton.icon(
              onPressed: () => ShareService.shareApp(btnCtx),
              icon: const Icon(Icons.share, size: 28),
              label: Text(
                context.tr('share_now'),
                style: const TextStyle(fontSize: 21),
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(64),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: ShareService.appInviteText),
              );
              if (context.mounted) {
                showSnack(context, context.tr('share_invite_copied'));
              }
            },
            icon: const Icon(Icons.copy),
            label: Text(context.tr('share_copy_invite')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => ShareService.openUrl(AppConfig.playStoreUrl),
            icon: const Icon(Icons.star_rate_rounded),
            label: Text(context.tr('share_rate')),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('share_where'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}
