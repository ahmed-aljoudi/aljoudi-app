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
    'بعد انطفاء الشاشة تنفتح بس لما التلفون يقفل فعلاً (مو وقت الانطفاء)',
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
      // الانطفاء ما يفتح الشاشة مباشرة: ينتظر القفل
      expect(offBody, isNot(contains('startActivity')));
      expect(offBody, isNot(contains('showLock')));
      expect(offBody, contains('main.post(waitLock)'));
      final wait = svc.substring(svc.indexOf('private val waitLock'));
      final waitBody = wait.substring(0, wait.indexOf('\n    }\n'));
      // الشاشة رجعت قبل القفل: ما نطلع شي
      expect(waitBody, contains('isInteractive) return'));
      expect(waitBody, contains('isKeyguardLocked'));
      // ما نستعمل شي يحتاج أندرويد ١٠ (التلفونات القديمة)
      expect(svc, isNot(contains('hasCallbacks')));
      // الخدمة تسمع رجعة الشاشة حتى توقف الانتظار
      expect(svc, contains('addAction(Intent.ACTION_SCREEN_ON)'));
      expect(svc, contains('main.removeCallbacks(waitLock)'));
    },
  );
}
