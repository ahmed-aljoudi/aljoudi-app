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
    '1.14.6: تنفتح والشاشة منطفية بس، وما تنفتح أبد وقت تشغيل الشاشة (التعليق)',
    () {
      final kt = File(
        'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
      ).readAsStringSync();
      final svc = kt.substring(
        kt.indexOf('class LockScreenService'),
        kt.indexOf('class LockActivity'),
      );
      final off = svc.substring(svc.indexOf('Intent.ACTION_SCREEN_OFF ->'));
      final offBody = off.substring(
        0,
        off.indexOf('Intent.ACTION_SCREEN_ON ->'),
      );
      // مقفول وقت الانطفاء: تنفتح فوراً والشاشة منطفية
      expect(offBody, contains('isKeyguardLocked'));
      expect(offBody, contains('showLock(ctx)'));
      // مو مقفول بعد: ننتظر والمعالج صاحي (العدّاد العادي يوكف بالنوم)
      expect(offBody, contains('holdWake()'));
      expect(offBody, contains('main.postDelayed(waitLock'));
      // تشغيل الشاشة: يوقف الانتظار بس، ولا يفتح شي
      final on = svc.substring(svc.indexOf('Intent.ACTION_SCREEN_ON ->'));
      final onLine = on.substring(0, on.indexOf('\n'));
      expect(onLine, contains('stopWaiting()'));
      expect(onLine, isNot(contains('showLock')));
      final wait = svc.substring(svc.indexOf('private val waitLock'));
      final waitBody = wait.substring(0, wait.indexOf('\n    }\n'));
      // الشاشة رجعت: ما نطلع شي
      expect(waitBody, contains('isInteractive'));
      expect(waitBody, contains('stopWaiting()'));
      // بعد أقصى انتظار تنفتح على كل حال (والشاشة بعدها منطفية)
      expect(waitBody, contains('gone >= WAIT_MAX'));
      expect(svc, contains('WAIT_MAX = 15_000L'));
      // قفل التشغيل محدود بوقت ويتحرر
      expect(svc, contains('acquire(WAIT_MAX'));
      expect(svc, contains('release()'));
      expect(svc, isNot(contains('hasCallbacks')));
      expect(svc, contains('addAction(Intent.ACTION_SCREEN_ON)'));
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
}
