import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'app.dart';
import 'services/app_info.dart';
import 'services/ayah_audio_store.dart';
import 'services/notification_service.dart';
import 'services/player_service.dart';
import 'services/printed_mushaf.dart';
import 'services/quran_service.dart';
import 'services/settings_service.dart';
import 'services/widget_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  await initializeDateFormatting();
  HijriCalendar.setLocal('ar');
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsService(prefs);

  await AppInfo.init();
  await QuranService.load();
  // مجلد أصوات الآيات النازلة (حتى التشغيل يعرفها بدون انتظار)
  unawaited(AyahAudioStore.init());
  // صفحات المصحف المطبوع: نازلة لو لا (من Google Play)
  unawaited(PrintedMushaf.refresh());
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
    await PlayerService.init();
    // صوت القرآن من داخل التطبيق (مستقل عن صوت الموبايل)
    unawaited(PlayerService.player.setVolume(settings.quranVolume));
  } catch (_) {
    // إذا فشل التشغيل بالخلفية، يبقى التطبيق يشتغل عادي
  }

  runApp(AljoodiApp(settings: settings));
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
