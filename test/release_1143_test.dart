// 1.14.3: فحص بالضغط لكل شي جديد (أحمد ٢٥ ك١: «اهم شي مابي اغلاط»)
import 'dart:io';
import 'package:aljoodi/config/media_config.dart';
import 'package:aljoodi/l10n/strings_ar.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:aljoodi/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
  });

  Future<SettingsService> settingsWith(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      ...prefs,
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  Future<void> pump(WidgetTester t, SettingsService s, Widget child) async {
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: child),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
  }

  test('تسع تصاميم، والأصلي هو الافتراضي', () async {
    expect(LockStyle.all.map((e) => e.id).toList(), [
      'classic',
      'youth',
      'men',
      'women',
      'neon',
      'gold',
      'day',
      'glass',
      'soft',
    ]);
    final s = await settingsWith({});
    expect(s.lockScreenStyle, 'classic');
    for (final st in LockStyle.all) {
      final name = kStringsAr['lockscreen_style_${st.id}'];
      expect(name, isNotNull, reason: st.id);
      expect(name!.contains('گ') || name.contains('چ'), isFalse);
    }
  });

  testWidgets('كل تصميم: الساعة تنرسم، والمسبحة تعدّ بالدكّة، بلا أخطاء', (
    t,
  ) async {
    for (final st in LockStyle.all) {
      final s = await settingsWith({'lockScreenStyle': st.id});
      await pump(t, s, const LockScreenPage());
      expect(find.byKey(ValueKey('lock_style_${st.id}')), findsOneWidget);
      expect(find.text(kStringsAr['lock_next_title']!), findsOneWidget);
      expect(t.takeException(), isNull, reason: '${st.id} clock');
      await t.tap(find.byKey(const ValueKey('lock_switch_page')));
      await t.pumpAndSettle();
      final before = s.tasbeehCount('subhan');
      await t.tap(find.byKey(const ValueKey('lock_tasbeeh')));
      await t.pump();
      expect(s.tasbeehCount('subhan'), before + 1, reason: st.id);
      expect(t.takeException(), isNull, reason: '${st.id} tasbeeh');
    }
  });

  testWidgets(
    '«مربعات»: العداد مثل الساعة (الساعات يسار)، والأزرار تفتح قسمها',
    (t) async {
      final s = await settingsWith({'lockScreenStyle': 'soft'});
      var opened = 0;
      await pump(t, s, LockScreenPage(onOpenApp: () => opened++));
      final h = t.getCenter(find.text(kStringsAr['soft_hours']!));
      final m = t.getCenter(find.text(kStringsAr['soft_minutes']!));
      final sec = t.getCenter(find.text(kStringsAr['soft_seconds']!));
      // أحمد ٢٥ ك١: «الدقاق والثواني بالعكس» — هسه مثل الساعة اللي فوك
      expect(
        h.dx < m.dx && m.dx < sec.dx,
        isTrue,
        reason: 'ساعات ثم دقايق ثم ثواني',
      );
      for (final sec in ['quran', 'tasbeeh', 'qibla', 'adhkar']) {
        await t.tap(find.byKey(ValueKey('soft_q_$sec')));
        await t.pump();
        expect(await s.takeLockOpen(), sec);
      }
      expect(opened, 4);
      expect(find.byKey(const ValueKey('soft_sunrise_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('soft_prayers')), findsOneWidget);
      // النسبة انشالت (أحمد: «شيل النسبه»)
      expect(find.textContaining('٪'), findsNothing);
    },
  );

  testWidgets('«مربعات»: بعد العشاء الفجر نفس الوقت بالبطاقة وبالصف', (
    t,
  ) async {
    final n = DateTime.now();
    PrayerService.debugNow = DateTime(n.year, n.month, n.day, 23, 30);
    addTearDown(() => PrayerService.debugNow = null);
    final s = await settingsWith({'lockScreenStyle': 'soft'});
    await pump(t, s, const LockScreenPage());
    final next = PrayerService.next(s);
    expect(next.prayer, PrayerName.fajr);
    final el = t.element(find.byKey(const ValueKey('soft_next_card')));
    final card = el.time(next.time);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('soft_next_card')),
        matching: find.text(card),
      ),
      findsOneWidget,
    );
    // الفجر بصف الصلوات نفس وقت البطاقة (مو فجر اليوم)
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('soft_prayers')),
        matching: find.text(card.split(' ').first),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'كل التصاميم بكل ساعات اليوم بلا نقص (١٠، ١١، ١٢ بالليل والنهار)',
    (t) async {
      final n = DateTime.now();
      addTearDown(() => PrayerService.debugNow = null);
      for (final st in LockStyle.all) {
        final s = await settingsWith({'lockScreenStyle': st.id});
        for (var h = 0; h < 24; h++) {
          PrayerService.debugNow = DateTime(n.year, n.month, n.day, h, 59, 59);
          await pump(t, s, const LockScreenPage());
          expect(t.takeException(), isNull, reason: '${st.id} الساعة $h');
        }
      }
    },
  );

  testWidgets(
    '«مربعات» السبحة: العدد والمجموع والتصفير والصوت بس (بلا الدورة)',
    (t) async {
      final s = await settingsWith({'lockScreenStyle': 'soft'});
      await pump(t, s, const LockScreenPage());
      await t.tap(find.byKey(const ValueKey('lock_switch_page')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('soft_target_card')), findsNothing);
      expect(find.text(kStringsAr['soft_target']!), findsNothing);
      expect(find.byKey(const ValueKey('lock_tasbeeh_total')), findsOneWidget);
      expect(find.byKey(const ValueKey('lock_tasbeeh_reset')), findsOneWidget);
      expect(find.byKey(const ValueKey('lock_tasbeeh_sound')), findsOneWidget);
      expect(find.byKey(const ValueKey('soft_tap_button')), findsOneWidget);
    },
  );

  testWidgets('«مربعات»: مربع الاستماع بمكان النسبة يتحكم بالمشغّل', (t) async {
    const ch = MethodChannel('aljoodi/lock_media');
    final calls = <String>[];
    Map<String, Object?>? state;
    var resumeOk = false;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(ch, (c) async {
      calls.add(c.method);
      if (c.method == 'state') return state;
      if (c.method == 'resume') return resumeOk;
      if (c.method == 'toggle' && state != null) {
        state = {...state!, 'playing': !(state!['playing'] as bool)};
      }
      return true;
    });
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(ch, null),
    );
    final s = await settingsWith({'lockScreenStyle': 'soft'});
    var opened = 0;
    await pump(t, s, LockScreenPage(onOpenApp: () => opened++));
    await t.pump();
    // ماكو «صوت فقط» سابق: الزر يفتح قسم الاستماع
    expect(find.byKey(const ValueKey('soft_listen_card')), findsOneWidget);
    expect(find.text('شغّل صوت فقط'), findsOneWidget);
    // ضغطة وحدة ما تشغّل (حتى ما يشتغل بالجيب)، لازم ضغطتين
    expect(find.text('اضغط مرتين للتشغيل'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('soft_listen_open')));
    await t.pump(const Duration(milliseconds: 400));
    expect(calls, isNot(contains('resume')));
    await t.tap(find.byKey(const ValueKey('soft_listen_open')));
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(find.byKey(const ValueKey('soft_listen_open')));
    await t.pump(const Duration(milliseconds: 400));
    expect(calls, contains('resume'));
    expect(await s.takeLockOpen(), 'listen_play');
    expect(opened, 1);
    // اكو «صوت فقط» سابق: يكمل منه بمكانه، بدون ما يفتح التطبيق
    resumeOk = true;
    await t.tap(find.byKey(const ValueKey('soft_listen_open')));
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(find.byKey(const ValueKey('soft_listen_open')));
    await t.pump(const Duration(milliseconds: 400));
    expect(opened, 1);
    // تلاوة شغالة: اسمها، وإيقاف وتشغيل وسابق وتالي
    state = {
      'title': 'سورة الكهف',
      'subtitle': 'القارئ',
      'playing': true,
      'live': false,
      'hasNext': true,
      'hasPrevious': true,
    };
    await t.pump(const Duration(seconds: 3));
    expect(find.text('سورة الكهف'), findsOneWidget);
    expect(find.text(kStringsAr['soft_listen_pause']!), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('soft_listen_toggle')));
    await t.pump();
    await t.pump();
    expect(calls, contains('toggle'));
    expect(find.text(kStringsAr['soft_listen_play']!), findsOneWidget);
    // موقّف: التشغيل بضغطتين، ضغطة وحدة ما تسوي شي
    final before = calls.where((c) => c == 'toggle').length;
    await t.tap(find.byKey(const ValueKey('soft_listen_toggle')));
    await t.pump(const Duration(milliseconds: 400));
    expect(calls.where((c) => c == 'toggle').length, before);
    await t.tap(find.byKey(const ValueKey('soft_listen_next')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('soft_listen_prev')));
    await t.pump();
    expect(calls, containsAll(['next', 'previous']));
    final prev = t.getCenter(find.byKey(const ValueKey('soft_listen_prev')));
    final next = t.getCenter(find.byKey(const ValueKey('soft_listen_next')));
    expect(prev.dx < next.dx, isTrue, reason: 'السابق يسار والتالي يمين');
    expect(t.takeException(), isNull);
  });

  testWidgets('الإعدادات: اختيار التصميم يتغيّر بالضغط', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('aljoodi/lock_screen'),
      (c) async => true,
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('aljoodi/lock_screen'),
        null,
      ),
    );
    final s = await settingsWith({'lockScreenOn': true});
    await pump(
      t,
      s,
      const Scaffold(body: SingleChildScrollView(child: LockScreenCard())),
    );
    for (final st in LockStyle.all.reversed) {
      final chip = find.byKey(ValueKey('lockscreen_style_${st.id}'));
      await t.ensureVisible(chip);
      await t.tap(chip);
      await t.pump();
      expect(s.lockScreenStyle, st.id);
    }
    // «شاشة الجودي» مؤجلة بـ١.١٥.٠: يرجع هذا الفحص وياها
  }, skip: !AppConfig.lockScreenFeature);

  test('أذان بسيم عزمي وعاصم جاويد مشالين (ما عجبوه)، والأذانات بلا مذهب', () {
    final ids = MediaConfig.adhanVoices.map((v) => v.id).toList();
    expect(ids, isNot(contains('fajr_besim')));
    expect(ids, isNot(contains('asim')));
    final files = MediaConfig.adhanVoices.map((v) => v.file).toList();
    expect(files, isNot(contains('adhan_besim')));
    expect(files, isNot(contains('adhan_asim')));
    expect(
      File('codemagic.yaml').readAsStringSync().contains('adhan_besim'),
      isFalse,
    );
    expect(
      File('codemagic.yaml').readAsStringSync().contains('adhan_asim'),
      isFalse,
    );
    // ولا مذهب بالأسماء
    for (final v in MediaConfig.adhanVoices) {
      expect(RegExp('سني|شيعي|سنة|شيعة').hasMatch(v.nameAr), isFalse);
    }
  });

  testWidgets('خط مكبّر (كبار السن): كل التصاميم بلا نقص', (t) async {
    for (final st in LockStyle.all) {
      final s = await settingsWith({'lockScreenStyle': st.id});
      t.view.physicalSize = const Size(360 * 3, 720 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 720),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: const LockScreenPage(),
              ),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 200));
      expect(t.takeException(), isNull, reason: '${st.id} clock');
      await t.tap(find.byKey(const ValueKey('lock_switch_page')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: '${st.id} tasbeeh');
    }
  });
}
