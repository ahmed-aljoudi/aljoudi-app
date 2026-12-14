import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// صفحة "شارك التطبيق" حتى الناس تنشره صدقة جارية
class ShareAppScreen extends StatelessWidget {
  const ShareAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('شارك التطبيق')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 52,
              backgroundColor: AppColors.green,
              child: Icon(
                Icons.volunteer_activism,
                color: AppColors.gold,
                size: 56,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'انشر الخير، والأجر لك ولهم',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.green,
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
          const Text(
            'رواه مسلم',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.textSoft),
          ),
          const SizedBox(height: 16),
          Card(
            color: AppColors.goldLight,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                AppConfig.dedication,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.duaFont,
                  fontSize: 21,
                  height: 1.7,
                  color: AppColors.green,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'كل واحد يحمّل التطبيق بسببك ويقرأ آية أو يسبّح أو يصلّي على وقتها، إلك مثل أجره إن شاء الله.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, height: 1.6),
          ),
          const SizedBox(height: 20),
          Builder(
            builder: (btnCtx) => FilledButton.icon(
              onPressed: () => ShareService.shareApp(btnCtx),
              icon: const Icon(Icons.share, size: 28),
              label: const Text(
                'شارك التطبيق هسه',
                style: TextStyle(fontSize: 21),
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
              if (context.mounted) showSnack(context, 'تم نسخ رسالة الدعوة');
            },
            icon: const Icon(Icons.copy),
            label: const Text('انسخ رسالة الدعوة'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => ShareService.openUrl(AppConfig.playStoreUrl),
            icon: const Icon(Icons.star_rate_rounded),
            label: const Text('قيّم التطبيق بالمتجر'),
          ),
          const SizedBox(height: 16),
          const Text(
            'تگدر تشاركه على واتساب، فيسبوك، انستغرام، تليكرام، أو أي تطبيق عندك.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}
