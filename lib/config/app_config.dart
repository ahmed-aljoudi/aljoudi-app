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

  /// «شاشة الجودي» فوق القفل: مؤجلة ومو بهاي النسخة (أحمد ٢٦ ك١ فكرة ٥:
  /// «نأجلها»). الكود باقي؛ ترجع بتحديث جاي بعد تصليح القفل (claude/lock-fix).
  /// لما ترجع: رجّع LockActivity وLockScreenService وLockScreenReceiver
  /// وإذني SYSTEM_ALERT_WINDOW وFOREGROUND_SERVICE_SPECIAL_USE بالـManifest.
  static const bool lockScreenFeature = false;

  // ---------------- طريقة حساب المواقيت الافتراضية ----------------
  // المستخدم يكدر يغيّرها من الإعدادات. القيم المتاحة:
  // iraq (التقويم الرسمي بالعراق)، mwl (رابطة العالم الإسلامي)، jafari (معهد ليفا - قم)،
  // umm_al_qura، egyptian، karachi، kuwait، qatar، dubai، turkiye، tehran
  static const String defaultCalcMethod = 'iraq';

  // ---------------- روابط التواصل (عبّيها قبل النشر) ----------------
  // اكتب رابط حساب انستغرام الكامل، مثلاً: https://instagram.com/aljoodi.app
  static const String instagramUrl = 'PUT_INSTAGRAM_LINK_HERE';

  // اكتب رابط صفحة فيسبوك الكامل، مثلاً: https://facebook.com/aljoodi.app
  static const String facebookUrl = 'PUT_FACEBOOK_LINK_HERE';

  // اكتب رقم الواتساب بالصيغة الدولية بدون + وبدون أصفار بالبداية
  // مثال لرقم عراقي: 9647701234567
  static const String whatsappNumber = '9647834377434';

  // الإيميل اللي يوصلك عليه الناس (زر "راسلنا بالإيميل")
  static const String contactEmail = 'ahmed19ahmed1968@gmail.com';

  // اسم المستخدم بتليغرام بدون @، مثلاً: aljoodi_app
  // إذا خليته فارغ '' الزر ما يطلع بالتطبيق
  static const String telegramUsername = '';

  // رابط مجموعة أو قناة المجتمع (واتساب أو تليغرام)، مثلاً:
  // https://chat.whatsapp.com/XXXX  أو  https://t.me/aljoodi_group
  // إذا خليته فارغ '' الزر ما يطلع بالتطبيق
  static const String communityUrl = '';

  // ---------------- روابط المتاجر (تنعرف بعد النشر) ----------------
  // رابط متجر بلي يصير تلقائياً من معرّف التطبيق، ما يحتاج تغيير:
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageId';

  // رابط متجر أبل: بعد ما ينقبل التطبيق، انسخ رابطه من App Store Connect وحطه هنا
  // مثال: https://apps.apple.com/app/id1234567890
  static const String appStoreUrl = 'PUT_APP_STORE_LINK_HERE';

  // ---------------- سياسة الخصوصية ----------------
  // بعد ما تنشر صفحة سياسة الخصوصية (موجودة بملف الشرح) حط رابطها هنا
  static const String privacyPolicyUrl =
      'https://sites.google.com/view/aljoodi-privacy';

  /// يرجع true إذا الرابط بعده ما متعبّي
  static bool isPlaceholder(String value) =>
      value.trim().isEmpty || value.startsWith('PUT_');
}
