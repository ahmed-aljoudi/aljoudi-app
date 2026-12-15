import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// صفحة التواصل: الروابط تتعدّل من ملف lib/config/app_config.dart
class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    if (AppConfig.isPlaceholder(url)) {
      showSnack(context, context.tr('contact_link_soon'));
      return;
    }
    final ok = await ShareService.openUrl(url);
    if (!ok && context.mounted) {
      showSnack(context, context.tr('contact_link_failed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    // الزر اللي قيمته فارغة أو بعدها ما متعبّية بملف app_config ما يطلع.
    bool has(String v) => !AppConfig.isPlaceholder(v);
    final buttons = <Widget>[
      if (has(AppConfig.whatsappNumber))
        _ContactButton(
          label: context.tr('contact_whatsapp'),
          icon: Icons.chat,
          color: const Color(0xFF1FA855),
          onTap: () =>
              _open(context, 'https://wa.me/${AppConfig.whatsappNumber}'),
        ),
      if (has(AppConfig.telegramUsername))
        _ContactButton(
          label: context.tr('contact_telegram'),
          icon: Icons.send_rounded,
          color: const Color(0xFF229ED9),
          onTap: () =>
              _open(context, 'https://t.me/${AppConfig.telegramUsername}'),
        ),
      if (has(AppConfig.contactEmail))
        _ContactButton(
          label: context.tr('contact_email'),
          icon: Icons.email_rounded,
          color: AppColors.primary,
          onTap: () => _open(context, 'mailto:${AppConfig.contactEmail}'),
        ),
      if (has(AppConfig.communityUrl))
        _ContactButton(
          label: context.tr('contact_community'),
          icon: Icons.groups_rounded,
          color: AppColors.primaryMid,
          onTap: () => _open(context, AppConfig.communityUrl),
        ),
      if (has(AppConfig.instagramUrl))
        _ContactButton(
          label: context.tr('contact_instagram'),
          icon: Icons.camera_alt_rounded,
          color: const Color(0xFFC13584),
          onTap: () => _open(context, AppConfig.instagramUrl),
        ),
      if (has(AppConfig.facebookUrl))
        _ContactButton(
          label: context.tr('contact_facebook'),
          icon: Icons.facebook,
          color: const Color(0xFF1877F2),
          onTap: () => _open(context, AppConfig.facebookUrl),
        ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('contact_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.primary,
              child: Icon(
                Icons.forum_rounded,
                color: AppColors.accent,
                size: 50,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            context.tr('contact_heading'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('contact_intro'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, height: 1.6),
          ),
          const SizedBox(height: 20),
          ...buttons,
          if (buttons.isEmpty)
            Text(
              context.tr('contact_link_soon'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, color: AppColors.textSoft),
            ),
          const SizedBox(height: 20),
          const GoldDivider(),
          const SizedBox(height: 12),
          Text(
            context.isAr
                ? AppConfig.dedication
                : context.tr('about_dedication'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 19,
              color: AppColors.primaryMid,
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
