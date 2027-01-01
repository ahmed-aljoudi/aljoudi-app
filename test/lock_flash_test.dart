import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// ٣١ ك١ (أحمد): رمشة سودة وقت التصفح أو الفيديو، وما صارت لما طفّى
/// «شاشة الجودي». السبب: كانت تنفتح وقت انطفاء الشاشة حتى لو التلفون مو
/// مقفول (مهلة الشاشة أو حسّاس القرب)، وخلفيتها سودة، وتتسكّر أول ما ترجع
/// الشاشة. هسه ما تنفتح إلا والتلفون مقفول. التجربة الكاملة بحالاتها:
///   bash tool/lock_sim/run.sh
void main() {
  final kt = File(
    'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
  ).readAsStringSync();

  String body(String start) {
    final i = kt.indexOf(start);
    expect(i, greaterThanOrEqualTo(0), reason: start);
    var depth = 0;
    for (var j = kt.indexOf('{', i); j < kt.length; j++) {
      if (kt[j] == '{') depth++;
      if (kt[j] == '}' && --depth == 0) return kt.substring(i, j + 1);
    }
    return kt.substring(i);
  }

  test('وقت انطفاء الشاشة: تنفتح بس إذا التلفون مقفول فعلاً', () {
    final show = body('private fun showLock(');
    final lockedAt = show.indexOf('LockScreen.locked(ctx)');
    final launchAt = show.indexOf('launch(ctx)');
    expect(lockedAt, greaterThan(0));
    expect(launchAt, greaterThan(lockedAt));
    expect(show.contains('scheduleCheck(ctx, 0)'), isTrue);
  });

  test('فتح الشاشة من مكان واحد بس (launch)', () {
    final starts = RegExp(
      r'startActivity\(\s*Intent\(ctx, LockActivity::class\.java\)',
    ).allMatches(kt);
    expect(starts.length, 1);
    expect(body('private fun launch(').contains('LockActivity::class'), isTrue);
  });

  test('فحص المنبّه ما يفتح والشاشة شغّالة أو والتلفون مفتوح', () {
    final f = body('fun showFromCheck(');
    expect(f.contains('LockScreen.interactive(ctx)'), isTrue);
    expect(f.contains('LockScreen.locked(ctx)'), isTrue);
    expect(kt.contains('ELAPSED_REALTIME_WAKEUP'), isTrue);
    // تشغيل الشاشة: يلغي الفحص ويبلّغ الشاشة المخفية تقرر، وما يفتح شي جديد
    final on = kt.substring(kt.indexOf('Intent.ACTION_SCREEN_ON -> {'));
    final onBody = on.substring(0, on.indexOf('}'));
    expect(onBody, contains('LockScreen.cancelCheck(ctx)'));
    expect(onBody, contains('LockActivity.current?.decide()'));
    expect(onBody, isNot(contains('launch(')));
  });

  test('حارس بالشاشة نفسها: تتسكّر قبل ما تنرسم إذا التلفون مفتوح', () {
    final c = body('override fun onCreate(savedInstanceState: Bundle?)');
    expect(
      c.contains('LockScreen.interactive(this) && !LockScreen.locked(this)'),
      isTrue,
    );
    expect(c.contains('finish()'), isTrue);
  });

  test('مستلم الفحص مسجّل بالـ manifest', () {
    final m = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(m.contains('android:name=".LockCheckReceiver"'), isTrue);
  });
}
