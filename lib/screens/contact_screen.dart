import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// صفحة التواصل: الروابط تتعدّل من ملف lib/config/app_config.dart
class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    if (AppConfig.isPlaceholder(url)) {
      showSnack(context, 'هذا الرابط راح ينضاف قريباً إن شاء الله');
      return;
    }
    final ok = await ShareService.openUrl(url);
    if (!ok && context.mounted) showSnack(context, 'ما گدرنا نفتح الرابط');
  }

  @override
  Widget build(BuildContext context) {
    final whatsappUrl = AppConfig.isPlaceholder(AppConfig.whatsappNumber)
        ? AppConfig.whatsappNumber
        : 'https://wa.me/${AppConfig.whatsappNumber}';
    return Scaffold(
      appBar: AppBar(title: const Text('تواصل معنا')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.green,
              child: Icon(Icons.forum_rounded, color: AppColors.gold, size: 50),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'يسعدنا نسمع منك',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.green,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'دزّلنا ملاحظتك أو اقتراحك أو إذا لگيت خطأ، حتى نطوّر التطبيق.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, height: 1.6),
          ),
          const SizedBox(height: 20),
          _ContactButton(
            label: 'واتساب',
            icon: Icons.chat,
            color: const Color(0xFF1FA855),
            onTap: () => _open(context, whatsappUrl),
          ),
          _ContactButton(
            label: 'انستغرام',
            icon: Icons.camera_alt_rounded,
            color: const Color(0xFFC13584),
            onTap: () => _open(context, AppConfig.instagramUrl),
          ),
          _ContactButton(
            label: 'فيسبوك',
            icon: Icons.facebook,
            color: const Color(0xFF1877F2),
            onTap: () => _open(context, AppConfig.facebookUrl),
          ),
          const SizedBox(height: 20),
          const GoldDivider(),
          const SizedBox(height: 12),
          Text(
            AppConfig.dedication,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 19,
              color: AppColors.greenMid,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 30),
        label: Text(label, style: const TextStyle(fontSize: 22)),
        style: FilledButton.styleFrom(
          backgroundColor: color,
          minimumSize: const Size.fromHeight(64),
        ),
      ),
    );
  }
}
