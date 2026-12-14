/// ============================================================
///  إعدادات تطبيق الجودي  —  هذا هو الملف اللي تعدّل بيه روابطك
/// ============================================================
///
/// كل شي يحتاج تغيير قبل النشر موجود هنا بمكان واحد.
/// بدّل النص اللي بين علامتي التنصيص ' ' بس، ولا تمسح الفواصل أو الفارزات.
class AppConfig {
  AppConfig._();

  // ---------------- اسم التطبيق ----------------
  static const String appNameAr = 'الجودي';
  static const String appNameEn = 'Aljoodi';

  /// معرّف التطبيق بالمتاجر (لا تغيّره بعد أول نشر أبداً)
  static const String packageId = 'com.aljoodi.app';

  // ---------------- الإهداء (الصدقة الجارية) ----------------
  static const String dedication =
      'صدقة جارية عن جود وسند وأهلي، نسألكم الدعاء لهم بالرحمة والمغفرة';

  // ---------------- طريقة حساب المواقيت الافتراضية ----------------
  // المستخدم يكدر يغيّرها من الإعدادات. القيم المتاحة:
  // mwl (رابطة العالم الإسلامي)، jafari (الجعفري)، umm_al_qura، egyptian،
  // karachi، kuwait، qatar، dubai، turkiye، tehran
  static const String defaultCalcMethod = 'mwl';

  // ---------------- روابط التواصل (عبّيها قبل النشر) ----------------
  // اكتب رابط حساب انستغرام الكامل، مثلاً: https://instagram.com/aljoodi.app
  static const String instagramUrl = 'PUT_INSTAGRAM_LINK_HERE';

  // اكتب رابط صفحة فيسبوك الكامل، مثلاً: https://facebook.com/aljoodi.app
  static const String facebookUrl = 'PUT_FACEBOOK_LINK_HERE';

  // اكتب رقم الواتساب بالصيغة الدولية بدون + وبدون أصفار بالبداية
  // مثال لرقم عراقي: 9647701234567
  static const String whatsappNumber = 'PUT_WHATSAPP_NUMBER_HERE';

  // ---------------- روابط المتاجر (تنعرف بعد النشر) ----------------
  // رابط متجر بلي يصير تلقائياً من معرّف التطبيق، ما يحتاج تغيير:
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageId';

  // رابط متجر أبل: بعد ما ينقبل التطبيق، انسخ رابطه من App Store Connect وحطه هنا
  // مثال: https://apps.apple.com/app/id1234567890
  static const String appStoreUrl = 'PUT_APP_STORE_LINK_HERE';

  // ---------------- سياسة الخصوصية ----------------
  // بعد ما تنشر صفحة سياسة الخصوصية (موجودة بملف الشرح) حط رابطها هنا
  static const String privacyPolicyUrl = 'PUT_PRIVACY_POLICY_LINK_HERE';

  /// يرجع true إذا الرابط بعده ما متعبّي
  static bool isPlaceholder(String value) => value.startsWith('PUT_');
}
