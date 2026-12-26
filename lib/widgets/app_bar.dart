import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// شريط فوق موحّد لكل الشاشات: سهم الرجوع بجهة (يبين وحده إذا اكو رجوع)،
/// وسهم الخروج من التطبيق بالجهة الثانية دائماً. الخروج مباشر بدون سؤال.
/// (طلب أحمد: سهل للكبار بالعمر، والسهمين دائماً بكل شاشة)
class JAppBar extends StatelessWidget implements PreferredSizeWidget {
  const JAppBar({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.leading,
    this.titleSpacing,
    this.toolbarHeight,
  });

  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget? leading;
  final double? titleSpacing;

  /// شريط أوطى (مثل المصحف بالوضع العرضي)
  final double? toolbarHeight;

  @override
  Size get preferredSize => Size.fromHeight(
    (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    // العنوان النصي يصغر شوية بدل ما ينقطع («مواقيت الـ..») لما يجنبه زر
    // «الإعدادات» بكلمته
    final t = title;
    return AppBar(
      title: t is Text
          ? FittedBox(fit: BoxFit.scaleDown, child: t)
          : t,
      leading: leading,
      titleSpacing: titleSpacing,
      toolbarHeight: toolbarHeight,
      bottom: bottom,
      actions: [...?actions, const ExitAppButton()],
    );
  }
}

/// سهم الخروج من التطبيق: صغير وشفاف شوية حتى ما يغطّي شي
class ExitAppButton extends StatelessWidget {
  const ExitAppButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const ValueKey('exit_app'),
      tooltip: context.tr('exit_app'),
      onPressed: () => SystemNavigator.pop(),
      icon: Opacity(
        opacity: 0.8,
        child: Transform.flip(
          flipX: Directionality.of(context) == TextDirection.rtl,
          child: const Icon(Icons.logout_rounded),
        ),
      ),
    );
  }
}

/// سهم الرجوع البارز: دائرة خفيفة وراه حتى يبين زين
Widget prominentBackIcon(BuildContext context) {
  final c = IconTheme.of(context).color ?? Colors.white;
  return Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: c.withValues(alpha: 0.18),
    ),
    child: const Icon(Icons.arrow_back_rounded),
  );
}

/// زر الإعدادات بالشريط فوق: الترس وجنبه كلمة «الإعدادات» حتى يبين مكانه
/// (أحمد ٢٦ ك١: «شفتها بس مو واضحة مكانها»). قارئ الشاشة يقرأ اسم القسم وياه.
class SettingsGearButton extends StatelessWidget {
  const SettingsGearButton({super.key, required this.onPressed, this.section});

  final VoidCallback onPressed;

  /// اسم القسم (مترجم) حتى يقرأه قارئ الشاشة: «الإعدادات، أوقات الصلاة»
  final String? section;

  @override
  Widget build(BuildContext context) {
    final word = context.tr('settings_title');
    final color = IconTheme.of(context).color;
    return Semantics(
      button: true,
      label: section == null ? word : '$word، $section',
      excludeSemantics: true,
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: const Icon(Icons.settings_rounded, size: 22),
        // الشريط ضيق: الكلمة ما تكبر أكثر من شوية حتى مع الخط الكبير،
        // وإذا طويلة بلغة ثانية تنقص بنقاط بدل ما تدفع باقي الأزرار
        label: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 92),
          child: Text(
            word,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.15),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
