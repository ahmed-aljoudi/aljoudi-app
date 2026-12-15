import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/daily_content.dart';
import '../l10n/strings.dart';
import '../utils/arabic.dart';
import 'alert_sounds.dart';
import 'prayer_service.dart';
import 'settings_service.dart';

/// التنبيهات كلها محلية على الجهاز:
///  - قبل الأذان بعدد دقائق، ووقت الأذان (بالصوت اللي يختاره المستخدم لكل صلاة)
///  - أذكار الصباح والمساء والنوم بوقت يختاره المستخدم
///  - تذكير بالاستغفار والذكر كل كم ساعة
///  - منبّه قبل الفجر، قيام الليل، الضحى، الوتر، السنن الرواتب
///  - أذكار بعد الفجر والمغرب، وحديث اليوم
/// تنجدول من جديد كل ما ينفتح التطبيق أو تتغيّر الإعدادات.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// لما المستخدم يضغط على تنبيه (مثلاً تنبيه أذكار الصباح) نبعث هنا
  /// قيمة الـ payload حتى الشاشة الرئيسية تفتح القسم المناسب.
  static final StreamController<String> taps =
      StreamController<String>.broadcast();
  static String? launchPayload;

  /// الآيفون يسمح بـ ٦٤ تنبيه مجدول بس، فنوزّعها
  static const int _iosLimit = 64;

  static const int _dhikrFromHour = 8; // تذكير الاستغفار من ٨ الصبح
  static const int _dhikrToHour = 22; // لحد ١٠ بالليل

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
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (r) {
        if (r.payload != null) taps.add(r.payload!);
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      launchPayload = launch!.notificationResponse?.payload;
    }
    await AlertSounds.prepareIosSounds();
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

  /// تفاصيل التنبيه حسب الصوت المختار.
  /// بالأندرويد كل صوت له قناة خاصة (لأن صوت القناة ما يتغيّر بعد ما تنسوى).
  static NotificationDetails details(
    AlertSound sound, {
    required String lang,
    required bool loud,
    bool important = true,
  }) {
    final loudKey = loud && !sound.isSilent ? '_alarm' : '';
    final channelId = 'aljoodi_${sound.id}$loudKey';
    final channelName =
        '${Strings.get(lang, 'notif_channel')}: ${lang == 'ar' ? sound.nameAr : sound.nameEn}';
    final android = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: Strings.get(lang, 'notif_channel_desc'),
      importance: important ? Importance.max : Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      playSound: !sound.isSilent,
      sound: sound.file == null
          ? null
          : RawResourceAndroidNotificationSound(sound.file),
      // على صوت المنبّه: يطلع عالي حتى لو صوت الوسائط أو الرنين واطي
      audioAttributesUsage: loud
          ? AudioAttributesUsage.alarm
          : AudioAttributesUsage.notification,
      styleInformation: const BigTextStyleInformation(''),
    );
    final ios = DarwinNotificationDetails(
      presentSound: !sound.isSilent,
      sound: sound.file == null ? null : '${sound.file}.wav',
      interruptionLevel: loud
          ? InterruptionLevel.timeSensitive
          : InterruptionLevel.active,
    );
    return NotificationDetails(android: android, iOS: ios);
  }

  /// يمسح التنبيهات القديمة ويجدول الجديدة حسب الإعدادات الحالية
  static Future<void> reschedule(SettingsService s) async {
    if (!_supported) return;
    try {
      await init();
      await _plugin.cancelAll();
      final lang = s.language;
      String t(String k, [Map<String, Object?>? a]) => Strings.get(lang, k, a);

      final mode = await _mode();
      final now = PrayerService.now();
      var id = 1;

      // ---------- الأذكار (تتكرر كل يوم بنفس الوقت) ----------
      var extras = 0;
      final adhkarSound = AlertSounds.byId(s.adhkarSound);
      final adhkar = [
        if (s.morningAdhkarOn)
          ('morning', s.morningAdhkarMinute, 'notif_morning_title'),
        if (s.eveningAdhkarOn)
          ('evening', s.eveningAdhkarMinute, 'notif_evening_title'),
        if (s.sleepAdhkarOn)
          ('sleep', s.sleepAdhkarMinute, 'notif_sleep_title'),
      ];
      for (final a in adhkar) {
        await _plugin.zonedSchedule(
          id: 500 + extras,
          title: t(a.$3),
          body: t('notif_adhkar_body'),
          scheduledDate: _nextAt(now, a.$2),
          notificationDetails: details(adhkarSound, lang: lang, loud: false),
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'adhkar:${a.$1}',
        );
        extras++;
      }

      // ---------- تذكير الاستغفار والذكر ----------
      if (s.dhikrReminderOn) {
        final dhikrSound = AlertSounds.byId(s.dhikrSound);
        final every = s.dhikrEveryHours.clamp(1, 12);
        var i = 0;
        for (var h = _dhikrFromHour; h <= _dhikrToHour; h += every) {
          final phrase = kDhikrPhrases[i % kDhikrPhrases.length];
          await _plugin.zonedSchedule(
            id: 600 + i,
            title: t('notif_dhikr_title'),
            body: phrase,
            scheduledDate: _nextAt(now, h * 60),
            notificationDetails: details(dhikrSound, lang: lang, loud: false),
            androidScheduleMode: mode,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'dhikr',
          );
          i++;
          extras++;
        }
      }

      // ---------- الوتر (كل يوم بنفس الوقت) ----------
      if (s.witrOn) {
        await _plugin.zonedSchedule(
          id: 700,
          title: t('notif_witr_title'),
          body: t('notif_witr_body'),
          scheduledDate: _nextAt(now, s.witrMinute),
          notificationDetails: details(adhkarSound, lang: lang, loud: false),
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'prayers',
        );
        extras++;
      }

      // ---------- مواقيت الصلاة والصلوات المستحبة (لكل يوم) ----------
      final perDay =
          5 * ((s.notifyBefore ? 1 : 0) + (s.notifyAtAdhan ? 1 : 0)) +
          (s.fajrWakeOn ? 1 : 0) +
          (s.tahajjudOn ? 1 : 0) +
          (s.duhaOn ? 1 : 0) +
          (s.afterFajrMaghribOn ? 2 : 0) +
          (s.dailyHadithOn ? 1 : 0);
      if (perDay == 0) return;
      final days = ((_iosLimit - extras) ~/ perDay).clamp(2, 6);
      final beforeSound = AlertSounds.tones.first;
      final soft = details(adhkarSound, lang: lang, loud: false);

      Future<void> at(
        tz.TZDateTime when,
        String title,
        String body,
        NotificationDetails d, {
        String? payload,
      }) async {
        if (!when.isAfter(now)) {
          id++;
          return;
        }
        await _plugin.zonedSchedule(
          id: id++,
          title: title,
          body: body,
          scheduledDate: when,
          notificationDetails: d,
          androidScheduleMode: mode,
          payload: payload,
        );
      }

      for (var d = 0; d < days; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        final times = PrayerService.forDate(day, s);
        final sunnah = PrayerService.sunnahFor(day, s);

        // منبّه قبل الفجر (على صوت المنبّه حتى يصحّي)
        if (s.fajrWakeOn) {
          final fajr = times.times[PrayerName.fajr]!;
          await at(
            fajr.subtract(Duration(minutes: s.fajrWakeMinutes)),
            t('notif_fajr_wake_title'),
            t('notif_fajr_wake_body', {'min': s.fajrWakeMinutes}),
            details(
              AlertSounds.byId(s.prayerSound('fajr')),
              lang: lang,
              loud: true,
            ),
            payload: 'prayers',
          );
        }

        // صلاة الضحى
        if (s.duhaOn) {
          await at(
            sunnah.duhaStart,
            t('notif_duha_title'),
            t('notif_duha_body', {'end': _clock(sunnah.duhaEnd, lang)}),
            soft,
            payload: 'prayers',
          );
        }

        // حديث اليوم
        if (s.dailyHadithOn) {
          final h = hadithOfDay(day);
          await at(
            _atMinute(day, s.dailyHadithMinute),
            t('notif_hadith_title'),
            lang == 'ar' ? '${h.text}\n${h.source}' : '${h.meaningEn} (${h.sourceEn})',
            soft,
            payload: 'hadith',
          );
        }

        for (final p in PrayerName.values) {
          if (!p.isPrayer) continue;
          final tm = times.times[p]!;
          final name = t('prayer_${p.key}');

          if (s.notifyBefore) {
            await at(
              tm.subtract(Duration(minutes: s.minutesBefore)),
              t('notif_before_title', {'min': s.minutesBefore, 'prayer': name}),
              t('notif_before_body'),
              details(beforeSound, lang: lang, loud: false, important: false),
            );
          }

          if (s.notifyAtAdhan) {
            final sound = AlertSounds.byId(s.prayerSound(p.key));
            var body = t('notif_adhan_body', {'city': s.city.localName(lang)});
            if (s.rawatibOn) {
              final r = t('rawatib_${p.key}');
              if (r.isNotEmpty && r != 'rawatib_${p.key}') body = '$body\n$r';
            }
            await at(
              tm,
              t('notif_adhan_title', {'prayer': name}),
              body,
              details(sound, lang: lang, loud: s.loudAlerts),
              payload: 'prayers',
            );
          }

          // أذكار خاصة بعد الفجر والمغرب: بعد الأذان بـ ٢٠ دقيقة (بعد ما يصلي)
          if (s.afterFajrMaghribOn &&
              (p == PrayerName.fajr || p == PrayerName.maghrib)) {
            await at(
              tm.add(const Duration(minutes: 20)),
              t(p == PrayerName.fajr
                  ? 'notif_after_fajr_title'
                  : 'notif_after_maghrib_title'),
              t('notif_after_fm_body'),
              soft,
              payload: 'adhkar:after_fajr_maghrib',
            );
          }
        }

        // قيام الليل: بداية الثلث الأخير
        if (s.tahajjudOn) {
          await at(
            sunnah.lastThird,
            t('notif_tahajjud_title'),
            t('notif_tahajjud_body', {'fajr': _clock(sunnah.nextFajr, lang)}),
            details(adhkarSound, lang: lang, loud: s.loudAlerts),
            payload: 'prayers',
          );
        }
      }
    } catch (e) {
      debugPrint('notification schedule error: $e');
    }
  }

  static tz.TZDateTime _atMinute(DateTime day, int minuteOfDay) =>
      tz.TZDateTime(
        PrayerService.location,
        day.year,
        day.month,
        day.day,
        minuteOfDay ~/ 60,
        minuteOfDay % 60,
      );

  static String _clock(DateTime t, String lang) {
    var h = t.hour % 12;
    if (h == 0) h = 12;
    final m = t.minute.toString().padLeft(2, '0');
    if (lang == 'ar') {
      return '${Arabic.digits('$h:$m')} ${t.hour < 12 ? 'ص' : 'م'}';
    }
    return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// أقرب وقت جاي بهذي الدقيقة من اليوم
  static tz.TZDateTime _nextAt(tz.TZDateTime now, int minuteOfDay) {
    var t = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      minuteOfDay ~/ 60,
      minuteOfDay % 60,
    );
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    return t;
  }

  /// تنبيه تجريبي فوري بالصوت المختار حتى المستخدم يسمعه
  static Future<void> showTest(SettingsService s, {String? soundId}) async {
    if (!_supported) return;
    await init();
    final sound = AlertSounds.byId(soundId ?? s.prayerSound('fajr'));
    await _plugin.show(
      id: 999,
      title: Strings.get(s.language, 'notif_test_title'),
      body: Strings.get(s.language, 'notif_test_body'),
      notificationDetails: details(sound, lang: s.language, loud: s.loudAlerts),
    );
  }
}

/// عبارات تذكير الاستغفار والذكر (تتبدّل كل مرة)
const List<String> kDhikrPhrases = [
  'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
  'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
  'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
  'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
  'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
  'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَٰهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
  'حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ',
];
