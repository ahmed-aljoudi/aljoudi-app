/// نصوص الشاشات الأصلية للتطبيق (ar)
const Map<String, String> kCoreStringsAr = {
  // ---------------- الرئيسية ----------------
  'home_share_app': 'شارك التطبيق',
  'home_settings': 'الإعدادات',
  'home_daily_dua': 'دعاء اليوم',
  'home_sections': 'الأقسام',
  'home_quran': 'القرآن الكريم',
  'home_adhkar': 'الأذكار',
  'home_tasbeeh': 'المسبحة',
  'home_qibla': 'اتجاه القبلة',
  'home_week_times': 'مواقيت الأسبوع',
  'home_contact': 'تواصل معنا',
  'home_about': 'عن التطبيق',
  'home_hijri_date': '{d} {m} {y} هـ',
  'home_next_prayer': 'الصلاة القادمة: {p}',
  'home_adhan_at': 'الأذان {t}',
  'home_time_left': 'الوقت المتبقي',
  'home_share': 'مشاركة',
  'home_copy': 'نسخ',
  'home_dua_copied': 'تم نسخ الدعاء',

  // ---------------- مرجع الآيات (دعاء اليوم والأذكار) ----------------
  'duas_ref_one': '{surah} - الآية {n}',
  'duas_ref_range': '{surah} - الآيات {from}-{to}',

  // ---------------- مواقيت الصلاة ----------------
  'prayers_title': 'مواقيت الصلاة',
  'prayers_settings_line': 'العصر: {asr}  •  التنبيه قبل الأذان بـ {n} دقائق',
  'prayers_asr_standard': 'مبكر',
  'prayers_asr_later': 'متأخر',
  'prayers_today_prefix': 'اليوم - ',
  'prayers_method_mwl': 'رابطة العالم الإسلامي',
  'prayers_method_jafari': 'معهد ليفا - قم',
  'prayers_method_umm_al_qura': 'أم القرى (مكة المكرمة)',
  'prayers_method_egyptian': 'الهيئة المصرية العامة للمساحة',
  'prayers_method_karachi': 'جامعة العلوم الإسلامية - كراتشي',
  'prayers_method_kuwait': 'الكويت',
  'prayers_method_qatar': 'قطر',
  'prayers_method_dubai': 'دبي',
  'prayers_method_turkiye': 'تركيا (ديانت)',
  'prayers_method_tehran': 'معهد الجيوفيزياء - طهران',

  // ---------------- القبلة ----------------
  'qibla_title': 'اتجاه القبلة',
  'qibla_no_sensor': 'جهازك ما بيه بوصلة',
  'qibla_aligned': 'أنت باتجاه القبلة ✅',
  'qibla_starting': 'جاري تشغيل البوصلة...',
  'qibla_turn_right': 'لف الموبايل نحو اليمين',
  'qibla_turn_left': 'لف الموبايل نحو اليسار',
  'qibla_bearing': 'القبلة من {city}: {deg}° من الشمال',
  'qibla_how_title': 'طريقة الاستخدام',
  'qibla_how_steps':
      '١. خلّي الموبايل مسطّح على كفّك أو على الطاولة.\n'
      '٢. لف بهدوء لحد ما يصير رمز الكعبة والخط الذهبي تحت السهم الأحمر.\n'
      '٣. ابتعد عن الحديد والسماعات والأجهزة الكهربائية.\n'
      '٤. إذا الاتجاه مو مضبوط، حرّك الموبايل بشكل رقم ٨ بالهوا حتى تتعاير البوصلة.',
  'qibla_low_accuracy': 'دقة البوصلة ضعيفة هسه، سوّي حركة رقم ٨ بالموبايل.',
  'qibla_selected_city': 'المدينة المختارة: {city} (تتغيّر من الإعدادات)',
  'qibla_north': 'ش',
  'qibla_east': 'شر',
  'qibla_south': 'ج',
  'qibla_west': 'غ',

  // ---------------- المسبحة ----------------
  'tasbeeh_title': 'المسبحة',
  'tasbeeh_reset': 'تصفير',
  'tasbeeh_reset_title': 'تصفير العداد',
  'tasbeeh_reset_message': 'راح يرجع عداد "{name}" إلى صفر. متأكد؟',
  'tasbeeh_reset_confirm': 'صفّر',
  'tasbeeh_reset_done': 'تم تصفير العداد',
  'tasbeeh_tap_label': 'اضغط للتسبيح',
  'tasbeeh_tap_here': 'اضغط هنا',
  'tasbeeh_total': 'المجموع الكلي',

  // ---------------- الأذكار ----------------
  'adhkar_title': 'الأذكار',
  'adhkar_count': '{n} ذكر',
  'adhkar_reset_title': 'تصفير العدادات',
  'adhkar_reset_message': 'راح ترجع كل عدادات "{name}" إلى صفر. متأكد؟',
  'adhkar_reset_confirm': 'صفّر',
  'adhkar_reset_done': 'تم تصفير العدادات',
  'adhkar_progress': 'أنجزت {done} من {total}',
  'adhkar_virtue': 'الفضل: {text}',
  'adhkar_share': 'مشاركة',
  'adhkar_copy': 'نسخ',
  'adhkar_copied': 'تم النسخ',
  'adhkar_done': 'تم ({n})',
  'adhkar_counter': '{count} من {total}',

  // ---------------- عن التطبيق ----------------
  'about_title': 'عن التطبيق',
  'about_version': 'الإصدار {v}',
  'about_dedication':
      'صدقة جارية عن جود وسند وأهلي، نسألكم الدعاء لهم بالرحمة والمغفرة',
  'about_privacy': 'سياسة الخصوصية',
  'about_privacy_text':
      'تطبيق الجودي ما يجمع أي معلومات شخصية، وما يحتاج حساب أو تسجيل دخول، وما بيه إعلانات ولا تتبّع.\n\n'
      '• نص القرآن والأذكار والمواقيت محفوظة داخل التطبيق وتشتغل بدون إنترنت.\n'
      '• الإنترنت يُستخدم بس لما تطلب انت: سماع التلاوات والإذاعات، التفاسير والترجمات، الأحاديث وشرحها، والمصحف الملوّن. هاي تنجاب من خدمات إسلامية مفتوحة، وما ننطيها أي معلومة عنك.\n'
      '• الموقع (GPS) اختياري: يُستخدم مرة وحدة لحساب المواقيت والقبلة ويبقى على جهازك، وتگدر تختار مدينتك من القائمة بداله.\n'
      '• البوصلة تُستخدم بس لعرض اتجاه القبلة وما تنحفظ.\n'
      '• إعداداتك وعلاماتك وختمتك وتنزيلاتك تنحفظ على جهازك فقط.\n'
      '• التنبيهات والصامت وقت الصلاة والويدجت كلها تشتغل على جهازك نفسه.\n'
      '• إذا شغّلت "نبهني إذا نزل تحديث"، التطبيق يسأل Google Play بس إذا اكو نسخة جديدة.\n\n'
      'إذا مسحت التطبيق، تنمسح كل بياناته من جهازك.',
  'about_privacy_full': 'سياسة الخصوصية الكاملة',
  'about_sources': 'المصادر',
  'about_sources_text':
      '• نص القرآن الكريم: مشروع تنزيل (Tanzil.net)، برخصة Creative Commons Attribution 3.0، منقول حرفياً بدون تعديل.\n'
      '• الأذكار: من كتاب حصن المسلم وكتب السنة المذكورة تحت كل ذكر.\n'
      '• التلاوات والإذاعات: mp3quran.net. صوت كل آية والتفاسير والترجمات والمصحف الملوّن: alquran.cloud.\n'
      '• الأحاديث وشرحها: موسوعة الأحاديث النبوية المترجمة HadeethEnc.com.\n'
      '• حساب المواقيت والقبلة: مكتبة Adhan المفتوحة المصدر (رخصة MIT). البحث عن المدن: Open-Meteo وGeoNames.\n'
      '• الخطوط: أميري (Amiri) وتجوال (Tajawal) برخصة SIL Open Font License.',
  'about_licenses': 'تراخيص المكتبات المستخدمة',

  // ---------------- تواصل معنا ----------------
  'contact_title': 'تواصل معنا',
  'contact_link_soon': 'هذا الرابط راح ينضاف قريباً إن شاء الله',
  'contact_link_failed': 'ما گدرنا نفتح الرابط',
  'contact_heading': 'يسعدنا نسمع منك',
  'contact_intro':
      'دزّلنا ملاحظتك أو اقتراحك أو إذا لگيت خطأ، حتى نطوّر التطبيق.',
  'contact_whatsapp': 'واتساب',
  'contact_instagram': 'انستغرام',
  'contact_facebook': 'فيسبوك',
  'contact_telegram': 'تليغرام',
  'contact_email': 'راسلنا بالإيميل',
  'contact_community': 'انضم لمجتمع الجودي',

  // ---------------- شارك التطبيق ----------------
  'share_title': 'شارك التطبيق',
  'share_heading': 'انشر الخير، والأجر لك ولهم',
  'share_hadith_meaning':
      'قال رسول الله ﷺ: «مَنْ دَلَّ عَلَى خَيْرٍ فَلَهُ مِثْلُ أَجْرِ فَاعِلِهِ»',
  'share_hadith_source': 'رواه مسلم',
  'share_reward_note':
      'كل واحد يحمّل التطبيق بسببك ويقرأ آية أو يسبّح أو يصلّي على وقتها، إلك مثل أجره إن شاء الله.',
  'share_now': 'شارك التطبيق هسه',
  'share_invite_copied': 'تم نسخ رسالة الدعوة',
  'share_copy_invite': 'انسخ رسالة الدعوة',
  'share_rate': 'قيّم التطبيق بالمتجر',
  'share_where':
      'تگدر تشاركه على واتساب، فيسبوك، انستغرام، تليكرام، أو أي تطبيق عندك.',
};
