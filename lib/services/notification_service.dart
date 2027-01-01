import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/daily_content.dart';
import '../l10n/strings.dart';
import '../utils/arabic.dart';
import 'alert_sounds.dart';
import 'prayer_service.dart';
import 'quran_service.dart';
import 'salawat.dart';
import '../data/fasting_data.dart';
import 'settings_service.dart';
import 'system_service.dart';
import 'widget_service.dart';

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
  // أندرويد يسمح بـ ٥٠٠ منبّه لكل تطبيق، نخلي هامش
  static const int _androidLimit = 400;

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
    await AlertSounds.checkBuiltIn();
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

  /// حالة الأذونات: (التنبيهات مسموحة؟، التوقيت الدقيق مسموح؟)
  static Future<(bool, bool)> status() async {
    if (!_supported) return (false, false);
    await init();
    if (defaultTargetPlatform != TargetPlatform.android) return (true, true);
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final on = await android?.areNotificationsEnabled() ?? false;
    final exact = await android?.canScheduleExactNotifications() ?? false;
    return (on, exact);
  }

  /// يفتح صفحة السماح بالتوقيت الدقيق (أندرويد ١٢ وفوق)
  static Future<void> requestExact() async {
    if (!_supported || defaultTargetPlatform != TargetPlatform.android) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestExactAlarmsPermission();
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

  /// رقم ثابت لنص (مو hashCode لأن هذا يتغيّر بين تشغيل وتشغيل)
  static String _stableHash(String v) {
    var h = 0x811c9dc5;
    for (final c in v.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(36);
  }

  /// تفاصيل التنبيه حسب الصوت المختار.
  /// بالأندرويد كل صوت له قناة خاصة (لأن صوت القناة ما يتغيّر بعد ما تنسوى).
  static NotificationDetails details(
    AlertSound sound, {
    required String lang,
    required bool loud,
    bool important = true,
    String channelSuffix = '',
  }) {
    final loudKey = loud && !sound.noSound ? '_alarm' : '';
    // صوت منزّل أو من الموبايل: رقم من عنوانه بالقناة، لأن قناة الأندرويد تحفظ
    // أول صوت انسوت بيه؛ إذا المستخدم مسح الأذان ونزّله مرة ثانية، القناة
    // القديمة تبقى على الملف الممسوح وتطلع جرس الموبايل بداله.
    final uriKey = sound.uri == null ? '' : '_${_stableHash(sound.uri!)}';
    final channelId = 'aljoodi_${sound.id}$uriKey$loudKey$channelSuffix';
    final channelName =
        '${Strings.get(lang, 'notif_channel')}: ${isArabicBase(lang) ? sound.nameAr : sound.nameEn}';
    final android = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: Strings.get(lang, 'notif_channel_desc'),
      importance: important ? Importance.max : Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      playSound: !sound.noSound,
      enableVibration: !sound.isSilent,
      sound: sound.uri != null
          ? UriAndroidNotificationSound(sound.uri!)
          : sound.file == null
          ? null
          : RawResourceAndroidNotificationSound(sound.file),
      // على صوت المنبّه: يطلع عالي حتى لو صوت الوسائط أو الرنين واطي
      audioAttributesUsage: loud && !sound.noSound
          ? AudioAttributesUsage.alarm
          : AudioAttributesUsage.notification,
      styleInformation: const BigTextStyleInformation(''),
    );
    final ios = DarwinNotificationDetails(
      presentSound: !sound.noSound,
      sound: sound.file == null || sound.id.startsWith('adhan_')
          ? null
          : '${sound.file}.wav',
      interruptionLevel: loud
          ? InterruptionLevel.timeSensitive
          : InterruptionLevel.active,
    );
    return NotificationDetails(android: android, iOS: ios);
  }

  /// الصامت التلقائي وقت الصلاة: نرسل للموبايل أوقات البداية والنهاية،
  /// وهو يبدّل الوضع ويرجّعه وحده حتى لو التطبيق مسكّر.
  static Future<void> _scheduleSilent(
    SettingsService s,
    DateTime now,
    int days,
  ) async {
    final windows = <int>[];
    if (s.silentOn) {
      for (var d = 0; d < days; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        final times = PrayerService.forDate(day, s);
        for (final p in PrayerName.values) {
          if (!p.isPrayer || !s.silentPrayers.contains(p.key)) continue;
          // من الأذان لحد ما تمر دقايق بعد الإقامة (الإقامة من إعداداتها)
          final start = times.times[p]!;
          final end = start.add(Duration(minutes: s.silentTotal(p.key)));
          if (end.isAfter(now)) {
            windows
              ..add(start.millisecondsSinceEpoch)
              ..add(end.millisecondsSinceEpoch);
          }
        }
      }
    }
    await SystemService.setSilentWindows(windows, s.silentMode);
  }

  /// يمسح التنبيهات القديمة ويجدول الجديدة حسب الإعدادات الحالية.
  /// الطلبات تمشي وحدة ورا الثانية: إذا اثنين اشتغلوا سوه، الثاني يمسح
  /// نص شغل الأول ويبقى أذان مكرر. هيج كل جدولة تكمل قبل اللي بعدها.
  static Future<void> reschedule(SettingsService s) {
    final next = _chain.then((_) => _reschedule(s));
    _chain = next.catchError((_) {});
    return next;
  }

  static Future<void> _chain = Future.value();

  static Future<void> _reschedule(SettingsService s) async {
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

      // ---------- وقت النوم: من النوم لحد بعد إقامة الفجر بشوية ----------
      // الاستغفار والصلاة على النبي ﷺ يسكتون بهذا الوقت. الأذان والصلاة
      // ما يتأثرون. وقت الفجر يتغيّر كل يوم شوية، فنحسبه من اليوم، ويتحدث
      // كل ما ينفتح التطبيق.
      final todayTimes = PrayerService.forDate(
        DateTime(now.year, now.month, now.day),
        s,
      );
      final fajr = todayTimes.times[PrayerName.fajr]!;
      final wake = s.sleepUntilFajr
          ? sleepWakeMinute(
              fajrMinute: fajr.hour * 60 + fajr.minute,
              iqamaAfter: s.iqamaAfter('fajr'),
              afterFajr: s.sleepAfterFajr,
            )
          : s.sleepTo;
      final awake = awakeWindow(
        sleepOn: s.sleepQuietOn,
        sleepFrom: s.sleepFrom,
        wake: wake,
      );
      final prayerMinutes = [
        for (final p in PrayerName.values)
          if (p.isPrayer)
            todayTimes.times[p]!.hour * 60 + todayTimes.times[p]!.minute,
      ];

      // ---------- تذكير الاستغفار والذكر ----------
      if (s.dhikrReminderOn) {
        final dhikrSound = AlertSounds.byId(s.dhikrSound);
        final plan = salawatPlan(
          every: s.dhikrEvery,
          from: awake.from,
          to: awake.to,
          quietAtPrayers: false,
          maxSlots: 48,
        );
        var i = 0;
        for (final m in plan.daily) {
          final phrase = kDhikrPhrases[i % kDhikrPhrases.length];
          await _plugin.zonedSchedule(
            id: 600 + i,
            title: t('notif_dhikr_title'),
            body: phrase,
            scheduledDate: _nextAt(now, m),
            notificationDetails: details(dhikrSound, lang: lang, loud: false),
            androidScheduleMode: mode,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'dhikr',
          );
          i++;
          extras++;
        }
      }

      // ---------- الصلاة على النبي ﷺ (اختياري) ----------
      if (s.salawatOn) {
        final plan = salawatPlan(
          every: s.salawatEvery,
          from: awake.from,
          to: awake.to,
          fridayMore: s.salawatFriday,
          quietAtPrayers: s.salawatQuietPrayers,
          prayerMinutes: prayerMinutes,
          maxSlots: defaultTargetPlatform == TargetPlatform.android ? 120 : 16,
        );
        final salSound = details(
          AlertSounds.byId(s.salawatSound),
          lang: lang,
          loud: false,
          important: false,
        );
        final ar = isArabicBase(lang);
        var i = 0;
        for (final m in plan.daily) {
          final txt = kSalawatTexts[i % kSalawatTexts.length];
          await _plugin.zonedSchedule(
            id: 1000 + i,
            title: t('notif_salawat_title'),
            body: ar ? txt.ar : txt.en,
            scheduledDate: _nextAt(now, m),
            notificationDetails: salSound,
            androidScheduleMode: mode,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'salawat',
          );
          i++;
          extras++;
        }
        var f = 0;
        for (final m in plan.friday) {
          await _plugin.zonedSchedule(
            id: 1200 + f,
            title: t('notif_salawat_title'),
            body: ar ? kSalawatFriday.ar : kSalawatFriday.en,
            scheduledDate: _nextWeekdayAt(now, DateTime.friday, m),
            notificationDetails: salSound,
            androidScheduleMode: mode,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            payload: 'salawat',
          );
          f++;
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
          5 *
              ((s.notifyBefore ? 1 : 0) +
                  (s.notifyAtAdhan ? 1 : 0) +
                  (s.iqamaOn ? 1 : 0)) +
          (s.fajrWakeOn ? 1 : 0) +
          (s.tahajjudOn ? 1 : 0) +
          (s.duhaOn ? 1 : 0) +
          (s.sunriseOn ? 1 : 0) +
          (s.afterFajrMaghribOn ? 2 : 0) +
          (s.afterOthersOn ? 3 : 0) +
          (s.dailyHadithOn ? 1 : 0) +
          (s.kahfOn ? 1 : 0) +
          (s.tarteelRemindOn ? 1 : 0) +
          (s.duaForUsOn ? 1 : 0) +
          (s.lockTimesShown ? 5 * _lockSteps(s) : 0) +
          (s.khatmaRemindOn && s.hasKhatma ? 1 : 0) +
          (s.fastReminders.isNotEmpty || s.suhoorOn || s.iftarOn ? 1 : 0) +
          (Fasting.isRamadan(now, s.hijriOffset) ||
                  Fasting.isRamadan(
                    now.add(const Duration(days: 6)),
                    s.hijriOffset,
                  )
              ? (s.suhoorOn ? 1 : 0) + (s.qadrOn ? 1 : 0)
              : 0);
      if (perDay == 0) {
        await _scheduleSilent(s, now, 14);
        await SystemService.setAdhanAlarms(const []);
        return;
      }
      // آيفون يسمح بـ ٦٤ تنبيه بس، فنجدول أيام أقل. أندرويد نجدول أسبوعين،
      // حتى لو ما فتح التطبيق فترة يبقى الأذان شغّال. (+١ لتذكير التجديد)
      final android = defaultTargetPlatform == TargetPlatform.android;
      final days = android
          ? ((_androidLimit - extras - 1) ~/ perDay).clamp(2, 14)
          : ((_iosLimit - extras - 1) ~/ perDay).clamp(2, 6);
      // وقت الأذان نفسه ينضبط كـ"منبّه" بالنظام: هذا أدق نوع، ما يتأخر
      // بوضع توفير البطارية، ويرجع ينضبط لو انطفى الجهاز
      final adhanMode = mode == AndroidScheduleMode.exactAllowWhileIdle
          ? AndroidScheduleMode.alarmClock
          : mode;
      final beforeSound = AlertSounds.tones.first;
      final soft = details(adhkarSound, lang: lang, loud: false);

      Future<void> at(
        tz.TZDateTime when,
        String title,
        String body,
        NotificationDetails d, {
        String? payload,
        AndroidScheduleMode? scheduleMode,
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
          androidScheduleMode: scheduleMode ?? mode,
          payload: payload,
        );
      }

      // الأذان من التطبيق نفسه (اختياري): حتى أي زر جانبي يوقفه.
      // يحتاج إذن التنبيهات الدقيقة، وإلا يبقى أذان الإشعار العادي.
      // ونفس الشي إذا نزّل صوت الأذان من داخل التطبيق (صوت الإشعار يمشي
      // على صوت الموبايل، فالتطبيق لازم يشغّله بنفسه حتى يقدر يوطّيه)
      final byApp =
          android &&
          (s.adhanButtonsStop || s.adhanVolume < 0.99) &&
          mode == AndroidScheduleMode.exactAllowWhileIdle;
      final adhanAlarms = <Map<String, Object?>>[];

      final dials = await _lockDials(s, now, days);
      if (s.lockTimesShown) await _showLockNow(s, dial: dials['now']);

      for (var d = 0; d < days; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        final times = PrayerService.forDate(day, s);
        final sunnah = PrayerService.sunnahFor(day, s);
        final ramadanToday = Fasting.isRamadan(day, s.hijriOffset);
        final hToday = Fasting.hijri(day, s.hijriOffset);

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
            scheduleMode: adhanMode,
          );
        }

        // قبل الشروق: آخر وقت صلاة الفجر (اختياري)
        if (s.sunriseOn) {
          final sun = times.times[PrayerName.sunrise]!;
          await at(
            sun.subtract(Duration(minutes: s.sunriseMinutes)),
            t('notif_sunrise_title'),
            t('notif_sunrise_body', {
              'min': s.sunriseMinutes,
              'time': _clock(sun, lang),
            }),
            details(beforeSound, lang: lang, loud: false, important: false),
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
            isArabicBase(lang)
                ? '${h.text}\n${h.source}'
                : '${h.meaningEn} (${h.sourceEn})',
            soft,
            payload: 'hadith',
          );
        }

        // تذكير الترتيل (الحفظ والمراجعة) بالوقت اللي يختاره
        if (s.tarteelRemindOn) {
          final due = s.tarteel.dueOn(day).length;
          await at(
            _atMinute(day, s.tarteelRemindMinute),
            t('notif_tarteel_title'),
            due > 0
                ? t('notif_tarteel_due', {'n': due})
                : t('notif_tarteel_body'),
            soft,
            payload: 'tarteel',
          );
        }

        // سورة الكهف صباح الجمعة
        if (s.kahfOn && day.weekday == DateTime.friday) {
          await at(
            _atMinute(day, s.kahfMinute),
            t('notif_kahf_title'),
            t('notif_kahf_body'),
            soft,
            payload: 'kahf',
          );
        }

        // تذكير أسبوعي بالدعاء لصاحب التطبيق: الجمعة بعد العصر بنص ساعة
        if (s.duaForUsOn && day.weekday == DateTime.friday) {
          await at(
            times.times[PrayerName.asr]!.add(const Duration(minutes: 30)),
            t('notif_dua_us_title'),
            t('notif_dua_us_body'),
            soft,
          );
        }

        // ورد الختمة اليومي
        if (s.khatmaRemindOn && s.hasKhatma) {
          final perDayPages = (QuranService.totalPages / s.khatmaDays).ceil();
          final dayNo =
              DateTime(day.year, day.month, day.day)
                  .difference(
                    DateTime(
                      s.khatmaStart!.year,
                      s.khatmaStart!.month,
                      s.khatmaStart!.day,
                    ),
                  )
                  .inDays +
              1;
          final target = (perDayPages * dayNo).clamp(
            1,
            QuranService.totalPages,
          );
          if (s.khatmaPage < QuranService.totalPages && dayNo <= s.khatmaDays) {
            await at(
              _atMinute(day, s.khatmaRemindMinute),
              t('notif_khatma_title'),
              t('notif_khatma_body', {'from': s.khatmaPage + 1, 'to': target}),
              soft,
              payload: 'khatma',
            );
          }
        }

        // أوقات الصلاة بقفل الشاشة: إشعار هادئ يتبدّل وقت كل صلاة
        if (s.lockTimesShown) {
          final five = [
            for (final p in PrayerName.values)
              if (p.isPrayer) p,
          ];
          for (var i = 0; i < five.length; i++) {
            final from = times.times[five[i]]!;
            final last = i == five.length - 1;
            final nextTimes = last
                ? PrayerService.forDate(
                    DateTime(day.year, day.month, day.day + 1),
                    s,
                  )
                : times;
            final next = last ? PrayerName.fajr : five[i + 1];
            final (title, body) = _lockText(t, lang, nextTimes, next);
            final to = nextTimes.times[next]!;
            final steps = _lockSteps(s);
            for (var k = 0; k < steps; k++) {
              final len = to.difference(from).inMilliseconds;
              final when = from.add(Duration(milliseconds: len * k ~/ steps));
              final end = from.add(
                Duration(milliseconds: len * (k + 1) ~/ steps),
              );
              await at(
                when,
                title,
                body,
                _lockDetails(
                  lang,
                  when,
                  to,
                  countdown: s.lockCountdown || _lockSteps(s) > 1,
                  dial:
                      dials[steps == 1
                          ? _dialId(day, i)
                          : '${_dialId(day, i)}_q$k'],
                  title: title,
                  body: body,
                  until: steps == 1 ? null : end,
                ),
                payload: 'prayers',
              );
            }
          }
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
              // «تضوي الشاشة قبل الأذان» (اختياري): أعلى أهمية بقناة خاصة
              s.beforeWake
                  ? details(
                      beforeSound,
                      lang: lang,
                      loud: false,
                      channelSuffix: '_wake',
                    )
                  : details(
                      beforeSound,
                      lang: lang,
                      loud: false,
                      important: false,
                    ),
            );
          }

          // برمضان: تنبيه المغرب يصير تنبيه الإفطار ويا دعاء الإفطار
          final iftarNow = ramadanToday && s.iftarOn && p == PrayerName.maghrib;
          final dua =
              '${isArabicBase(lang) ? kIftarDua.ar : kIftarDua.en} (${isArabicBase(lang) ? kIftarDua.sourceAr : kIftarDua.sourceEn})';
          if (s.notifyAtAdhan) {
            // الجرس يمّ وقت الصلاة: صامتة = هزاز بلا صوت (مو مطفي)
            final muted = s.isPrayerMuted(p.key);
            final sound = muted
                ? AlertSounds.vibrate
                : AlertSounds.byId(s.prayerSound(p.key));
            var body = t('notif_adhan_body', {'city': s.city.localName(lang)});
            if (s.rawatibOn) {
              final r = t('rawatib_${p.key}');
              if (r.isNotEmpty && r != 'rawatib_${p.key}') body = '$body\n$r';
            }
            if (iftarNow) body = '$dua\n$body';
            final loud =
                !muted &&
                (s.loudAlerts ||
                    (s.silentOn && s.silentPrayers.contains(p.key)));
            final title = iftarNow
                ? t('notif_iftar_title')
                : t('notif_adhan_title', {'prayer': name});
            // الأذان المنزّل أو من ملف الموبايل: التطبيق يشغّله بنفسه دائماً
            // (إذا التوقيت الدقيق مسموح)، لأن بعض الموبايلات (مثل هونر) تطلع
            // جرس الموبايل بدال ملف الأذان إذا انترك للإشعار
            final viaApp =
                byApp ||
                (android &&
                    sound.uri != null &&
                    mode == AndroidScheduleMode.exactAllowWhileIdle);
            if (viaApp && !muted && !sound.noSound) {
              if (tm.isAfter(now)) {
                // بدون قيم فارغة: الأندرويد يقرأ null كنص «null»
                adhanAlarms.add({
                  't': tm.millisecondsSinceEpoch,
                  'file': ?sound.file,
                  'uri': ?sound.uri,
                  // الأذان المنزّل: بدايته هادئة وتعلى بالتدريج (٨ ثواني)
                  if (sound.id.startsWith('dl_')) 'fade': true,
                  'loud': loud,
                  'title': title,
                  'body': body,
                  'stop': t('player_stop'),
                  'channelName': t('notif_channel'),
                  'vol': s.adhanVolume,
                  'buttons': s.adhanButtonsStop,
                });
              }
              id++; // نفس الأرقام حتى باقي التنبيهات ما تتغيّر
              continue;
            }
            await at(
              tm,
              title,
              body,
              // إذا الصامت يبدي وية الأذان، الأذان يطلع على صوت المنبّه
              // حتى الهزاز ما يقطعه
              details(sound, lang: lang, loud: loud),
              payload: iftarNow ? 'fasting' : 'prayers',
              scheduleMode: adhanMode,
            );
          } else if (iftarNow) {
            await at(
              tm,
              t('notif_iftar_title'),
              dua,
              soft,
              payload: 'fasting',
              scheduleMode: adhanMode,
            );
          }

          // تنبيه الإقامة (اختياري): بعد الأذان بالدقائق اللي اختارها
          if (s.iqamaOn) {
            await at(
              tm.add(Duration(minutes: s.iqamaAfter(p.key))),
              t('notif_iqama_title', {'prayer': name}),
              t('notif_iqama_body'),
              details(AlertSounds.byId(s.iqamaSound), lang: lang, loud: false),
              payload: 'prayers',
              scheduleMode: adhanMode,
            );
          }

          // أذكار خاصة بعد الفجر والمغرب: بعد الأذان بالدقايق اللي اختارها (الأصل ٢٠)
          if (s.afterFajrMaghribOn &&
              (p == PrayerName.fajr || p == PrayerName.maghrib)) {
            await at(
              tm.add(Duration(minutes: s.afterPrayerMinutes)),
              t(
                p == PrayerName.fajr
                    ? 'notif_after_fajr_title'
                    : 'notif_after_maghrib_title',
              ),
              t('notif_after_fm_body'),
              soft,
              payload: p == PrayerName.fajr
                  ? 'adhkar:after_fajr'
                  : 'adhkar:after_maghrib',
            );
          }

          // أذكار بعد الظهر والعصر والعشاء (اختياري، طافي بالأساس)
          if (s.afterOthersOn &&
              (p == PrayerName.dhuhr ||
                  p == PrayerName.asr ||
                  p == PrayerName.isha)) {
            await at(
              tm.add(Duration(minutes: s.afterPrayerMinutes)),
              t('notif_after_prayer_title', {'prayer': name}),
              t('notif_after_fm_body'),
              soft,
              payload: 'adhkar:after_${p.key}',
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

        // ---------- رمضان: السحور وليالي العشر الأواخر ----------
        if (ramadanToday) {
          final fajr = times.times[PrayerName.fajr]!;
          if (s.suhoorOn) {
            await at(
              fajr.subtract(Duration(minutes: s.suhoorMinutes)),
              t('notif_suhoor_title'),
              t('notif_suhoor_body', {'fajr': _clock(fajr, lang)}),
              details(adhkarSound, lang: lang, loud: s.loudAlerts),
              payload: 'fasting',
            );
          }
          // ليلة ٢١ و٢٣ و٢٥ و٢٧ و٢٩ تبدي بمغرب اليوم ٢٠ و٢٢ ...
          if (s.qadrOn &&
              hToday != null &&
              hToday.hDay >= 20 &&
              hToday.hDay.isEven) {
            await at(
              times.times[PrayerName.isha]!.add(const Duration(minutes: 30)),
              t('notif_qadr_title'),
              isArabicBase(lang)
                  ? '${kQadrDua.ar} (${kQadrDua.sourceAr})'
                  : '${kQadrDua.en} (${kQadrDua.sourceEn})',
              soft,
              payload: 'fasting',
            );
          }
        }

        // ---------- تذكير الصيام بالليلة اللي قبل ----------
        final tomorrow = DateTime(day.year, day.month, day.day + 1);
        final hTomorrow = Fasting.hijri(tomorrow, s.hijriOffset);
        final evening = _atMinute(day, s.fastRemindMinute);
        if (hTomorrow != null &&
            hTomorrow.hMonth == 9 &&
            hTomorrow.hDay == 1 &&
            (s.suhoorOn || s.iftarOn)) {
          await at(
            evening,
            t('notif_ramadan_start_title'),
            t('notif_ramadan_start_body'),
            soft,
            payload: 'fasting',
          );
        } else {
          final occ = Fasting.occasionsOn(
            tomorrow,
            s.hijriOffset,
            only: s.fastReminders,
          );
          if (occ.isNotEmpty) {
            final h = occ.first.hadiths.first;
            await at(
              evening,
              t('notif_fast_title'),
              [
                for (final o in occ) o.remind(lang),
                isArabicBase(lang)
                    ? '${h.ar} (${h.sourceAr})'
                    : '${h.en} (${h.sourceEn})',
              ].join('\n'),
              soft,
              payload: 'fasting',
            );
          }
        }
      }

      await _scheduleSilent(s, now, days);
      await SystemService.setAdhanAlarms(adhanAlarms);
      // التعبئة الجاية بالخلفية (كل يوم تقريباً)
      await SystemService.scheduleRefresh();

      // آخر يوم مجدول: تذكير صغير يفتح التطبيق حتى نجهّز الأيام الجاية
      final last = DateTime(now.year, now.month, now.day + days - 1);
      await at(
        PrayerService.forDate(
          last,
          s,
        ).times[PrayerName.dhuhr]!.add(const Duration(minutes: 45)),
        t('notif_refresh_title'),
        t('notif_refresh_body'),
        soft,
        payload: 'prayers',
      );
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

  /// عنوان ونص إشعار قفل الشاشة: الصلاة الجاية، وتحتها الخمس أوقات
  static (String, String) _lockText(
    String Function(String, [Map<String, Object?>?]) t,
    String lang,
    DayTimes day,
    PrayerName next,
  ) {
    final title = t('lock_next', {
      'prayer': t('prayer_${next.key}'),
      'time': _clock(day.times[next]!, lang),
    });
    // سطر لكل صلاة: الاسم ومقابيله وقته، ملزوقين (مسافات ما تنكسر) حتى ما
    // ينقسم الزوج على سطرين، والقادمة عليها علامة
    const rlm = '\u200F';
    const nb = '\u00A0';
    final body = [
      for (final p in PrayerName.values)
        if (p.isPrayer)
          '$rlm${p == next ? '◀$nb' : '$nb$nb$nb'}'
              '${t('prayer_${p.key}').replaceAll(' ', nb)}$nb$nb·$nb$nb'
              '${_clock(day.times[p]!, lang).replaceAll(' ', nb)}',
    ].join('\n');
    return (title, body);
  }

  /// إشعار هادئ (بدون صوت ولا اهتزاز) يبين بقفل الشاشة، وبيه عدّاد
  /// تنازلي للصلاة الجاية (النظام يعدّه، فما يصرف بطارية).
  /// يختفي وحده وقت الصلاة الجاية وينطلع بداله الإشعار الجديد.
  static NotificationDetails _lockDetails(
    String lang,
    DateTime from,
    DateTime next, {
    required bool countdown,
    String? dial,
    String title = '',
    String body = '',
    DateTime? until,
  }) {
    // صورة الساعة: صغيرة جنب الإشعار، وتكبر لما ينسحب الإشعار لتحت
    final pic = dial != null && dial.isNotEmpty && File(dial).existsSync()
        ? FilePathAndroidBitmap(dial)
        : null;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'aljoodi_lock_times',
        Strings.get(lang, 'lock_times'),
        channelDescription: Strings.get(lang, 'lock_times_hint'),
        importance: Importance.defaultImportance,
        priority: Priority.low,
        playSound: false,
        enableVibration: false,
        onlyAlertOnce: true,
        silent: true,
        ongoing: true,
        autoCancel: false,
        visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.status,
        showWhen: countdown,
        when: countdown ? next.millisecondsSinceEpoch : null,
        usesChronometer: countdown,
        chronometerCountDown: countdown,
        timeoutAfter: until != null
            ? until.difference(from).inMilliseconds + 3000
            : next.difference(from).inMilliseconds + 30000,
        // يا ساعة كبيرة يا أرقام، مو الثنين: الصورة الصغيرة جنب الإشعار ما
        // تنقرى، فالساعة تطلع بس كبيرة لما ينسحب الإشعار
        styleInformation: pic == null
            ? BigTextStyleInformation(body, contentTitle: title)
            : BigPictureStyleInformation(
                pic,
                contentTitle: title,
                hideExpandedLargeIcon: true,
              ),
      ),
    );
  }

  /// الساعة الرملية بقفل الشاشة: صورتها تتبدّل ٦ مرات بكل فترة بين صلاتين
  /// (الرمل ينزل)، والأرقام جنبها تعدّ لحالها كل ثانية.
  static int _lockSteps(SettingsService s) =>
      s.lockClock && s.lockDialStyle == 'hourglass' ? 6 : 1;

  static String _dialId(DateTime day, int i) =>
      'd${day.year}${day.month.toString().padLeft(2, '0')}'
      '${day.day.toString().padLeft(2, '0')}_$i';

  /// يجهّز صور ساعة قفل الشاشة لكل فترة بين صلاتين (أندرويد بس).
  /// إذا الساعة مطفية، يمسح الصور القديمة. يرجع id ← مسار الصورة.
  static Future<Map<String, String>> _lockDials(
    SettingsService s,
    DateTime now,
    int days,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.android) return const {};
    final five = [
      for (final p in PrayerName.values)
        if (p.isPrayer) p,
    ];
    final lang = s.language;
    final names = [for (final p in five) Strings.get(lang, 'prayer_${p.key}')];
    if (!s.lockTimesShown || !s.lockClock) {
      await WidgetService.lockDials(
        const [],
        names,
        s.lockDialTheme,
        size: s.lockDialSize,
        clock: s.lockDialStyle,
        marker: s.lockDialMarker,
      );
      return const {};
    }
    List<int> ms(DayTimes d) => [
      for (final p in five) d.times[p]!.millisecondsSinceEpoch,
    ];
    final specs = <Map<String, Object>>[];
    // الفترة اللي إحنا بيها هسه
    for (var d = 0; d < 2 && specs.isEmpty; d++) {
      final day = PrayerService.forDate(
        DateTime(now.year, now.month, now.day + d),
        s,
      );
      for (var i = 0; i < five.length; i++) {
        if (day.times[five[i]]!.isAfter(now)) {
          specs.add({
            'id': 'now',
            't': ms(day),
            'next': i,
            'at': now.millisecondsSinceEpoch,
          });
          break;
        }
      }
    }
    for (var d = 0; d < days; d++) {
      final day = DateTime(now.year, now.month, now.day + d);
      final times = PrayerService.forDate(day, s);
      final tomorrow = PrayerService.forDate(
        DateTime(day.year, day.month, day.day + 1),
        s,
      );
      for (var i = 0; i < five.length; i++) {
        if (!times.times[five[i]]!.isAfter(now)) continue;
        final last = i == five.length - 1;
        final from = times.times[five[i]]!.millisecondsSinceEpoch;
        final to = (last ? tomorrow : times)
            .times[five[last ? 0 : i + 1]]!
            .millisecondsSinceEpoch;
        final steps = _lockSteps(s);
        for (var k = 0; k < steps; k++) {
          specs.add({
            'id': steps == 1 ? _dialId(day, i) : '${_dialId(day, i)}_q$k',
            't': ms(last ? tomorrow : times),
            'next': last ? 0 : i + 1,
            'at': from + (to - from) * k ~/ steps,
          });
        }
      }
    }
    final paths = await WidgetService.lockDials(
      specs,
      names,
      s.lockDialTheme,
      size: s.lockDialSize,
      clock: s.lockDialStyle,
      marker: s.lockDialMarker,
    );
    if (paths == null || paths.length != specs.length) return const {};
    return {
      for (var i = 0; i < specs.length; i++)
        if (paths[i].isNotEmpty) specs[i]['id']! as String: paths[i],
    };
  }

  /// يطلّع إشعار قفل الشاشة هسه (للفترة لحد الصلاة الجاية)
  static Future<void> _showLockNow(SettingsService s, {String? dial}) async {
    final lang = s.language;
    String t(String k, [Map<String, Object?>? a]) => Strings.get(lang, k, a);
    final now = PrayerService.now();
    for (var d = 0; d < 2; d++) {
      final day = PrayerService.forDate(
        DateTime(now.year, now.month, now.day + d),
        s,
      );
      for (final p in PrayerName.values) {
        if (!p.isPrayer) continue;
        final tm = day.times[p]!;
        if (tm.isAfter(now)) {
          final (title, body) = _lockText(t, lang, day, p);
          DateTime? until;
          final steps = _lockSteps(s);
          if (steps > 1) {
            final from = PrayerService.previous(s);
            final len = tm.difference(from).inMilliseconds;
            for (var k = 1; k <= steps; k++) {
              final b = from.add(Duration(milliseconds: len * k ~/ steps));
              if (b.isAfter(now)) {
                until = b;
                break;
              }
            }
          }
          await _plugin.show(
            id: 998,
            title: title,
            body: body,
            notificationDetails: _lockDetails(
              lang,
              now,
              tm,
              countdown: s.lockCountdown || _lockSteps(s) > 1,
              dial: dial,
              title: title,
              body: body,
              until: until,
            ),
            payload: 'prayers',
          );
          return;
        }
      }
    }
  }

  static String _clock(DateTime t, String lang) {
    var h = t.hour % 12;
    if (h == 0) h = 12;
    final m = t.minute.toString().padLeft(2, '0');
    if (isArabicBase(lang)) {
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

  static tz.TZDateTime _nextWeekdayAt(
    tz.TZDateTime now,
    int weekday,
    int minuteOfDay,
  ) {
    var t = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      minuteOfDay ~/ 60,
      minuteOfDay % 60,
    );
    while (t.weekday != weekday || !t.isAfter(now)) {
      t = t.add(const Duration(days: 1));
    }
    return t;
  }

  /// تنبيه تجريبي فوري بالصوت المختار حتى المستخدم يسمعه
  /// تجربة حقيقية: تنبيه بعد دقيقة بنفس طريقة الأذان، حتى المستخدم يسكّر التطبيق
  /// ويقفل الشاشة ويتأكد إنه يرن. يرجّع وقت التنبيه.
  static Future<DateTime?> scheduleTest(
    SettingsService s, {
    String? soundId,
    int seconds = 60,
  }) async {
    if (!_supported) return null;
    await init();
    final sound = AlertSounds.byId(soundId ?? s.prayerSound('fajr'));
    final mode = await _mode();
    final at = tz.TZDateTime.now(tz.UTC).add(Duration(seconds: seconds));
    await _plugin.zonedSchedule(
      id: 998,
      title: Strings.get(s.language, 'notif_test_title'),
      body: Strings.get(s.language, 'notif_test_later_body'),
      scheduledDate: at,
      notificationDetails: details(sound, lang: s.language, loud: s.loudAlerts),
      androidScheduleMode: mode == AndroidScheduleMode.exactAllowWhileIdle
          ? AndroidScheduleMode.alarmClock
          : mode,
    );
    return at.toLocal();
  }

  /// زر «اسمعه» بجنب كل صوت: يشغّل الأذان نفسه بمشغّل التطبيق (مثل وقت الصلاة).
  /// إذا ما كدر (مو أندرويد، أو اهتزاز فقط) يطلع إشعار التجربة مثل قبل.
  static Future<void> preview(SettingsService s, String soundId) async {
    final sound = AlertSounds.byId(soundId);
    if (!sound.noSound && (sound.uri != null || sound.file != null)) {
      final ok = await SystemService.previewSound(
        id: sound.id,
        uri: sound.uri,
        file: sound.uri == null ? sound.file : null,
        loud: s.loudAlerts,
        fade: sound.id.startsWith('dl_'),
      );
      if (ok) return;
    }
    await showTest(s, soundId: soundId);
  }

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
