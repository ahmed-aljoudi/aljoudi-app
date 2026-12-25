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
}
