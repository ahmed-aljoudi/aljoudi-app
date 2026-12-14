import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

/// المشاركة: تفتح قائمة المشاركة مال الجهاز
/// (واتساب، فيسبوك، انستغرام، تليكرام، وكل التطبيقات اللي عندك)
class ShareService {
  ShareService._();

  static String get _footer {
    final b = StringBuffer('\n\n— من تطبيق ${AppConfig.appNameAr} 🌿');
    b.write('\nللأندرويد: ${AppConfig.playStoreUrl}');
    if (!AppConfig.isPlaceholder(AppConfig.appStoreUrl)) {
      b.write('\nللآيفون: ${AppConfig.appStoreUrl}');
    }
    return b.toString();
  }

  static Rect? _origin(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// مشاركة دعاء أو آية أو ذكر
  static Future<void> shareText(
    BuildContext context,
    String text, {
    String? reference,
  }) async {
    final body = StringBuffer(text.trim());
    if (reference != null && reference.isNotEmpty) {
      body.write('\n[$reference]');
    }
    body.write(_footer);
    await SharePlus.instance.share(
      ShareParams(text: body.toString(), sharePositionOrigin: _origin(context)),
    );
  }

  static String get appInviteText {
    final b = StringBuffer();
    b.writeln('أدعوك لتحميل تطبيق ${AppConfig.appNameAr} 🌿');
    b.writeln(
      'مواقيت الصلاة، القرآن الكريم كامل، الأذكار، المسبحة، واتجاه القبلة.',
    );
    b.writeln('مجاني وبدون إعلانات، ويشتغل بدون إنترنت.');
    b.writeln();
    b.writeln('${AppConfig.dedication}.');
    b.writeln();
    b.writeln('للأندرويد: ${AppConfig.playStoreUrl}');
    if (!AppConfig.isPlaceholder(AppConfig.appStoreUrl)) {
      b.writeln('للآيفون: ${AppConfig.appStoreUrl}');
    }
    b.write('\n«الدال على الخير كفاعله»');
    return b.toString();
  }

  /// مشاركة التطبيق نفسه (صدقة جارية)
  static Future<void> shareApp(BuildContext context) async {
    await SharePlus.instance.share(
      ShareParams(
        text: appInviteText,
        subject: 'تطبيق ${AppConfig.appNameAr}',
        sharePositionOrigin: _origin(context),
      ),
    );
  }

  /// يفتح رابط خارجي (انستغرام، فيسبوك، واتساب، المتجر)
  static Future<bool> openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
