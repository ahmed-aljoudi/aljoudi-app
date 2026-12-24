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
    return AppBar(
      title: title,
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
