import 'dart:async';

import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'app.dart';
import 'lock/lock_app.dart';
import 'services/app_info.dart';
import 'services/ayah_audio_store.dart';
import 'services/lock_screen_service.dart';
import 'services/notification_service.dart';
import 'services/player_service.dart';
import 'services/printed_mushaf.dart';
import 'services/quran_service.dart';
import 'services/adhan_downloads.dart';
import 'services/quran_text_api.dart';
import 'services/tarteel_model.dart';
import 'services/settings_service.dart';
import 'services/journal_file.dart';
import 'services/widget_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  await initializeDateFormatting();
  HijriCalendar.setLocal('ar');
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();
  // «مذكراتي» بملف لحالها ما يدخل بنسخة Google (لازم قبل قراءة الإعدادات)
  try {
    JournalFile.dir = (await getApplicationSupportDirectory()).path;
  } catch (_) {}
  final settings = SettingsService(prefs);

  await AppInfo.init();
  await QuranService.load();
  // صور المصحف المطبوع انشالت: نمسح اللي نزل قبل حتى المساحة ترجع
  unawaited(PrintedMushaf.purgeOld(prefs));
  // التفاسير والترجمات صارت من مصادر مرخّصة: نمسح النصوص القديمة مرة وحدة
  unawaited(QuranTextApi.purgeOldSources(prefs));
  // نماذج Tarteel القديمة (٤٣ و٨٢ ميغا) انشالت: نرجّع مساحتها
  unawaited(TarteelModels.purgeOld());
  // مجلد أصوات الآيات النازلة (حتى التشغيل يعرفها بدون انتظار)
  unawaited(AyahAudioStore.init());
  // «شاشة الجودي» فوق القفل: ترجع تشتغل إذا كانت مشغّلة (مطفأة بالأصل: ما نسوي شي).
  // (إذا انشالت بنسخة جاية بـAppConfig.lockScreenFeature، ينطفي إعدادها بهدوء)
  unawaited(settings.dropLockScreenIfOff());
  // «أذان عاقب عزيز» و«أذان طويل» انشالوا (١.١٥.١): نمسح نسختهم المنزّلة
  unawaited(
    AdhanDownloads.purgeRemoved(settings)
        .then((_) => AdhanDownloads.replaceOldTakbeer(settings))
        .then((_) => AdhanDownloads.shrinkOldDownloads(settings)),
  );
  // مربع الشاشة الرئيسية أوقات الصلاة بس (١.١٥.١): مربع ساعة قديم يتحدّث للأوقات
  unawaited(WidgetService.update(settings));
  if (settings.lockScreenOn) unawaited(LockScreenService.apply(settings));
  // مربع الاستماع بشاشة القفل يسأل ويتحكم بنفس المشغّل
  const MethodChannel(
    'aljoodi/media',
  ).setMethodCallHandler(PlayerService.handleLockMedia);
  if (settings.quranFontId == AppTheme.madinahFontId) {
    try {
      await QuranService.loadHafs();
    } catch (_) {
      // إذا ما تحمّل، يبقى المصحف بالنص العادي
    }
  }
  await NotificationService.init();
  // مشغّل التلاوة والإذاعة (يشتغل بالخلفية ويظهر بشاشة القفل)
  try {
    // ما ننتظر أكثر من ثواني: لو المشغّل ما جاوب، التطبيق ينفتح عادي
    // والمشغّل يكمل تجهيزه وحده (التلاوة تنتظره لما تبدي)
    await PlayerService.init().timeout(const Duration(seconds: 6));
    // صوت القرآن من داخل التطبيق (مستقل عن صوت الموبايل)
    unawaited(PlayerService.player.setVolume(settings.quranVolume));
  } catch (_) {
    // إذا فشل التشغيل بالخلفية، يبقى التطبيق يشتغل عادي
  }

  runApp(AljoodiApp(settings: settings));
}

/// «شاشة الجودي» فوق قفل الموبايل: محرّك لحاله يشتغل من الخدمة
/// (يبقى جاهز حتى الشاشة تطلع فوراً لما يشتغل الموبايل).
@pragma('vm:entry-point')
Future<void> lockMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  await initializeDateFormatting();
  HijriCalendar.setLocal('ar');
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsService(prefs);
  // كل ما تطلع الشاشة نقرا آخر الإعدادات والعدّاد من التطبيق
  const MethodChannel('aljoodi/lock_screen').setMethodCallHandler((c) async {
    if (c.method == 'refresh') {
      await prefs.reload();
      settings.reloadAll();
    }
    return null;
  });
  runApp(LockApp(settings: settings));
}

/// يشتغل بالخلفية بدون واجهة (من الموبايل نفسه): كل يوم تقريباً، بعد إعادة التشغيل،
/// بعد التحديث، ولما يتغيّر الوقت. يعيد جدولة الأذان والتذكيرات ويسكّر.
@pragma('vm:entry-point')
Future<void> backgroundReschedule() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    tzdata.initializeTimeZones();
    await initializeDateFormatting();
    HijriCalendar.setLocal('ar');
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsService(prefs);
    await NotificationService.init();
    await NotificationService.reschedule(settings);
    await WidgetService.update(settings);
  } catch (e) {
    debugPrint('background reschedule: $e');
  }
  try {
    await const MethodChannel('aljoodi/background').invokeMethod('done');
  } catch (_) {}
}
