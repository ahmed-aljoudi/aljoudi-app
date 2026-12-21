import 'package:in_app_review/in_app_review.dart';

import 'share_service.dart';

/// «قيّم الجودي»: يفتح صفحة التطبيق بالمتجر وقت ما يريد (ما ينفرض على أحد).
/// إذا المتجر ما انفتح نفتح صفحة Google Play بالمتصفح.
class RateService {
  RateService._();

  static const playUrl =
      'https://play.google.com/store/apps/details?id=com.aljoodi.app';

  static Future<void> open() async {
    try {
      await InAppReview.instance.openStoreListing();
    } catch (_) {
      await ShareService.openUrl(playUrl);
    }
  }
}
