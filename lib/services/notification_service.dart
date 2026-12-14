import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer_service.dart';
import 'settings_service.dart';

/// تنبيهات الصلاة: قبل الأذان بعدد دقائق (افتراضياً ١٠)، ووقت الأذان.
/// التنبيهات تنجدول محلياً على الجهاز، وتتجدد كل ما ينفتح التطبيق.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// كم يوم نجدول قدّام. الآيفون يسمح بـ ٦٤ تنبيه بس،
  /// فـ ٦ أيام × ٥ صلوات × ٢ تنبيه = ٦٠ تنبيه
  static const int _daysAhead = 6;

  static const _adhanChannel = AndroidNotificationDetails(
    'aljoodi_adhan',
    'وقت الأذان',
    channelDescription: 'تنبيه عند دخول وقت الصلاة',
    importance: Importance.max,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
    styleInformation: BigTextStyleInformation(''),
  );

  static const _beforeChannel = AndroidNotificationDetails(
    'aljoodi_before',
    'قبل الأذان',
    channelDescription: 'تذكير قبل دخول وقت الصلاة',
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
  );

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init() async {
    if (!_supported || _ready) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);
    _ready = true;
  }

  /// يطلب إذن التنبيهات (ويطلب إذن التوقيت الدقيق بالأندرويد)
  static Future<bool> requestPermissions() async {
    if (!_supported) return false;
    await init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission() ?? false;
      final exact = await android?.canScheduleExactNotifications() ?? false;
      if (!exact) {
        await android?.requestExactAlarmsPermission();
      }
      return granted;
    } else {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          false;
    }
  }

  static Future<AndroidScheduleMode> _mode() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final exact = await android?.canScheduleExactNotifications() ?? false;
    // إذا المستخدم ما سمح بالتوقيت الدقيق، نستخدم توقيت تقريبي حتى ما توگف التنبيهات
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// يمسح التنبيهات القديمة ويجدول الجديدة حسب الإعدادات الحالية
  static Future<void> reschedule(SettingsService s) async {
    if (!_supported) return;
    try {
      await init();
      await _plugin.cancelAll();
      if (!s.notifyBefore && !s.notifyAtAdhan) return;

      final mode = await _mode();
      final now = PrayerService.now();
      var id = 1;
      for (var d = 0; d < _daysAhead; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        final times = PrayerService.forDate(day, s);
        for (final p in PrayerName.values) {
          if (!p.isPrayer) continue;
          final t = times.times[p]!;

          if (s.notifyBefore) {
            final before = t.subtract(Duration(minutes: s.minutesBefore));
            if (before.isAfter(now)) {
              await _schedule(
                id: id,
                when: before,
                title: 'باقي ${s.minutesBefore} دقائق على أذان ${p.ar}',
                body: 'تهيّأ للصلاة، توضّأ واستعد 🤍',
                details: const NotificationDetails(
                  android: _beforeChannel,
                  iOS: DarwinNotificationDetails(presentSound: true),
                ),
                mode: mode,
              );
            }
          }
          id++;

          if (s.notifyAtAdhan && t.isAfter(now)) {
            await _schedule(
              id: id,
              when: t,
              title: 'حان الآن موعد أذان ${p.ar}',
              body: 'حسب توقيت ${s.city.name} — حيّ على الصلاة',
              details: const NotificationDetails(
                android: _adhanChannel,
                iOS: DarwinNotificationDetails(presentSound: true),
              ),
              mode: mode,
            );
          }
          id++;
        }
      }
    } catch (e) {
      debugPrint('notification schedule error: $e');
    }
  }

  static Future<void> _schedule({
    required int id,
    required tz.TZDateTime when,
    required String title,
    required String body,
    required NotificationDetails details,
    required AndroidScheduleMode mode,
  }) {
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: when,
      notificationDetails: details,
      androidScheduleMode: mode,
    );
  }

  /// تنبيه تجريبي فوري حتى المستخدم يتأكد إن التنبيهات شغّالة
  static Future<void> showTest() async {
    if (!_supported) return;
    await init();
    await _plugin.show(
      id: 999,
      title: 'تجربة تنبيه الجودي',
      body: 'التنبيهات شغّالة إن شاء الله ✅',
      notificationDetails: const NotificationDetails(
        android: _adhanChannel,
        iOS: DarwinNotificationDetails(presentSound: true),
      ),
    );
  }
}
