import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme/app_theme.dart';

/// زخرفة ذهبية بسيطة تفصل بين الأقسام
class GoldDivider extends StatelessWidget {
  const GoldDivider({super.key, this.width = 120});
  final double width;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width: width / 2, height: 1.5, color: AppColors.accent),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.star, size: 14, color: AppColors.accent),
        ),
        Container(width: width / 2, height: 1.5, color: AppColors.accent),
      ],
    );
  }
}

/// عنوان قسم
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.icon, this.trailing});
  final String text;
  final IconData? icon;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.accent, size: 26),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: AppColors.primary),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// نافذة تأكيد قبل أي عملية مهمة (مسح أو تصفير).
/// المستخدم يضغط الزر أولاً، وبعدين لازم يأكد من هاي النافذة.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'نعم، أكيد',
  String cancelLabel = 'لا، رجوع',
  bool danger = true,
}) async {
  HapticFeedback.mediumImpact();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// زر مربّع كبير للصفحة الرئيسية
class BigTile extends StatelessWidget {
  const BigTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final deco = AppDeco.surface();
    final radius = deco.borderRadius as BorderRadius;
    return DecoratedBox(
      decoration: deco,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, c) {
              // بالشبكة الضيقة (٤ بالسطر) نصغّر الأيقونة والخط حتى ما يطفح
              final small = c.maxWidth < 90;
              // الاسم بسطرين: الأيقونة تصغر شوية حتى يبين الاسم كامل
              final two = !small && twoLines(label).contains('\n');
              final badge = small ? 40.0 : (two ? 44.0 : 52.0);
              return Padding(
                padding: EdgeInsets.symmetric(
                  vertical: small ? 6 : (two ? 8 : 14),
                  horizontal: small ? 3 : 6,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (AppDeco.depth)
                      Icon3D(icon, size: small ? 42 : (two ? 46 : 56))
                    else
                      Container(
                        width: badge,
                        height: badge,
                        decoration: AppDeco.iconBadge(),
                        child: Icon(
                          icon,
                          color: AppColors.primary,
                          size: small ? 23 : (two ? 26 : 30),
                        ),
                      ),
                    SizedBox(height: small ? 4 : (two ? 5 : 8)),
                    // الاسم كامل بسطرين، ويصغر شوية إذا طويل بدل ما ينقص
                    Flexible(
                      child: two
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                twoLines(label),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                  height: 1.2,
                                ),
                              ),
                            )
                          : Text(
                              label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: small ? 14 : 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                height: small ? 1.2 : null,
                              ),
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// أيقونة مجسّمة (للشكل المجسّم): كرة ملوّنة بلمعة من فوك وظل ناعم تحت،
/// والأيقونة بيضاء بظل خفيف. رسم بسيط بلا تغبيش، فيبقى خفيف على الموبايلات.
class Icon3D extends StatelessWidget {
  const Icon3D(this.icon, {super.key, this.size = 56, this.color});
  final IconData icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = color ?? AppColors.primary;
    final light = Color.lerp(base, Colors.white, .45)!;
    final deep = Color.lerp(base, Colors.black, .30)!;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-.35, -.45),
                radius: .95,
                colors: [light, base, deep],
                stops: const [0, .55, 1],
              ),
              boxShadow: [
                BoxShadow(
                  color: deep.withValues(alpha: .45),
                  blurRadius: size * .16,
                  offset: Offset(0, size * .09),
                ),
              ],
            ),
          ),
          // لمعة فوك
          Positioned(
            top: size * .07,
            child: Container(
              width: size * .62,
              height: size * .30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.all(
                  Radius.elliptical(size * .31, size * .15),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: .55),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Icon(
            icon,
            size: size * .54,
            color: Colors.white,
            shadows: [
              Shadow(
                color: deep.withValues(alpha: .6),
                blurRadius: 3,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// سهم "افتح": يأشر لليسار بالعربي ولليمين بالإنكليزي
class GoChevron extends StatelessWidget {
  const GoChevron({super.key, this.color});
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Icon(rtl ? Icons.chevron_left : Icons.chevron_right, color: color);
  }
}

/// تنعرض إذا ماكو إنترنت أو صار خطأ بالتحميل
class NetErrorView extends StatelessWidget {
  const NetErrorView({super.key, required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 64, color: AppColors.primaryMid),
            const SizedBox(height: 12),
            Text(
              context.tr('net_error'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(context.tr('retry')),
            ),
          ],
        ),
      ),
    );
  }
}

/// سطر صغير يذكر مصدر المحتوى (أمانة وشكر لأصحابه)
class SourceNote extends StatelessWidget {
  const SourceNote({super.key, required this.textKey});
  final String textKey;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(
        context.tr(textKey),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: AppColors.textSoft),
      ),
    );
  }
}

/// تأكيد بضغطتين: الضغطة الأولى على الزر، والثانية بنافذة التأكيد
/// (للمسح والتصفير). يرجع true إذا المستخدم أكّد.
Future<bool> confirmDanger(
  BuildContext context, {
  required String titleKey,
  required String messageKey,
}) {
  return confirmAction(
    context,
    title: context.tr(titleKey),
    message: context.tr(messageKey),
    confirmLabel: context.tr('confirm_yes'),
    cancelLabel: context.tr('confirm_no'),
  );
}

/// يقسم الاسم على سطرين بالتساوي (كلمة بسطر للكلمتين)
String twoLines(String label) {
  final w = label.trim().split(RegExp(r'\s+'));
  if (w.length < 2) return label;
  final k = (w.length + 1) ~/ 2;
  return '${w.take(k).join(' ')}\n${w.skip(k).join(' ')}';
}
