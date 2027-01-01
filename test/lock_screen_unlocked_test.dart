// ٢٥ ك١ (أحمد): «شاشة الجودي» طلعت فوك التطبيقات وهو يستخدم التلفون (كل ٣-٤
// دقايق، مع مهلة انطفاء الشاشة). لازم تطلع بس إذا التلفون مقفول فعلاً.
// الكود بـ Kotlin، فنتأكد من الشرط بالملف نفسه قبل كل بناء.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('شاشة الجودي تتسكّر بنفسها إذا التلفون مو مقفول', () {
    final kt = File(
      'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
    ).readAsStringSync();
    final act = kt.substring(kt.indexOf('class LockActivity'));
    final resume = act.substring(act.indexOf('override fun onResume()'));
    expect(
      resume.substring(0, resume.indexOf('\n    }')),
      contains('closeIfUnlocked()'),
    );
    final fn = act.substring(act.indexOf('private fun closeIfUnlocked'));
    final body = fn.substring(0, fn.indexOf('\n    }'));
    expect(body, contains('isKeyguardLocked'));
    expect(body, contains('finish()'));
    // والشاشة منطفية ما نسكّرها (القفل ممكن يجي بعد شوية)
    expect(body, contains('isInteractive'));
    // ولا أي مؤقت يفتح الشاشة: بس انطفاء الشاشة
    final svc = kt.substring(
      kt.indexOf('class LockScreenService'),
      kt.indexOf('class LockActivity'),
    );
    expect(
      'LockActivity::class.java'.allMatches(svc).length,
      1,
      reason: 'الشاشة تنفتح من مكان واحد بس',
    );
    expect(svc, contains('Intent.ACTION_SCREEN_OFF'));
  });

  test(
    '1.14.7: تنفتح وقت انطفاء الشاشة مباشرة (طريقة 1.14.4)، بلا انتظار يوكف بالنوم',
    () {
      final kt = File(
        'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
      ).readAsStringSync();
      final svc = kt.substring(
        kt.indexOf('class LockScreenService'),
        kt.indexOf('class LockActivity'),
      );
      final recv = svc.substring(svc.indexOf('private val screen'));
      final body = recv.substring(0, recv.indexOf('\n    }\n'));
      expect(body, contains('Intent.ACTION_SCREEN_OFF -> showLock(ctx)'));
      expect(body, contains('showLock(ctx)'));
      // لا انتظار ولا مؤقت ولا قفل تشغيل (HONOR يوقفها والشاشة منطفية)
      expect(svc, isNot(contains('waitLock')));
      expect(svc, isNot(contains('WakeLock')));
      // تشغيل الشاشة ما يفتح أي شي: بس يلغي فحص القفل (٣١ ك١)
      final on = svc.substring(svc.indexOf('ACTION_SCREEN_ON -> {'));
      final onBody = on.substring(0, on.indexOf('}'));
      expect(onBody, contains('LockScreen.cancelCheck(ctx)'));
      expect(onBody, isNot(contains('launch(')));
      expect(onBody, isNot(contains('startActivity')));
      // وإذا رجّع الشاشة والتلفون مو مقفول تتسكّر وحدها
      expect(kt, contains('closeIfUnlocked()'));
    },
  );

  test('الخدمة ترجع وحدها إذا التلفون سكّرها (التحديث اليومي والويدجت)', () {
    final kt = File(
      'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
    ).readAsStringSync();
    expect(kt, contains('fun ensureRunning(ctx: Context)'));
    expect(kt, contains('LockScreenService.instance != null) return'));
    final bg = File(
      'android/app/src/main/kotlin/com/aljoodi/app/BackgroundRefresh.kt',
    ).readAsStringSync();
    expect(bg, contains('LockScreen.ensureRunning(context)'));
    final w = File(
      'android/app/src/main/kotlin/com/aljoodi/app/PrayerWidget.kt',
    ).readAsStringSync();
    expect('LockScreen.ensureRunning(ctx)'.allMatches(w).length, 2);
  });

  test(
    '1.15.4: المحرّك يتجهّز بعيد عن وقت الرجوع، والشاشة تتسكّر إذا ما رسمت',
    () {
      final kt = File(
        'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
      ).readAsStringSync();
      final svc = kt.substring(
        kt.indexOf('class LockScreenService'),
        kt.indexOf('class LockActivity'),
      );
      // تجهيز بعد تشغيل الخدمة وبعد فتح القفل
      expect(svc, contains('main.postDelayed(warmTask, 2000)'));
      expect(svc, contains('Intent.ACTION_USER_PRESENT'));
      expect(svc, contains('f.addAction(Intent.ACTION_USER_PRESENT)'));
      // نقص الذاكرة: يشيل المحرّك بس والشاشة مو ظاهرة، مو لأن التطبيق راح للخلفية
      expect(svc, contains('override fun onTrimMemory'));
      expect(svc, contains('!LockActivity.showing'));
      expect(svc, isNot(contains('TRIM_MEMORY_UI_HIDDEN')));
      final act = kt.substring(kt.indexOf('class LockActivity'));
      expect(act, contains('override fun onFlutterUiDisplayed()'));
      expect(act, contains('FIRST_FRAME_MS = 2000L'));
      // العدّ يبدي بس والشاشة شغّالة
      final sw = act.substring(act.indexOf('private fun startWatchdog'));
      expect(sw.substring(0, sw.indexOf('\n    }')), contains('isInteractive'));
      expect(act, contains('LockScreen.markShown(this)'));
      final main = File(
        'android/app/src/main/kotlin/com/aljoodi/app/MainActivity.kt',
      ).readAsStringSync();
      expect(main, contains('"status" -> result.success('));
      expect(main, contains('flutter.lockScreenLastShown'));
    },
  );
}
