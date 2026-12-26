import 'package:aljoodi/services/recite_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

// نص المصحف (رسم عثماني) مثل ما بالتطبيق
const fatiha2 = ['ٱلْحَمْدُ', 'لِلَّهِ', 'رَبِّ', 'ٱلْعَٰلَمِينَ'];
const ikhlas = [
  'قُلْ', 'هُوَ', 'ٱللَّهُ', 'أَحَدٌ', //
  'ٱللَّهُ', 'ٱلصَّمَدُ',
];

void main() {
  test('رسم المصحف يطابق الكلام العادي', () {
    expect(reciteWordMatches('العالمين', 'ٱلْعَٰلَمِينَ'), isTrue);
    expect(reciteWordMatches('الرحمن', 'ٱلرَّحْمَٰنِ'), isTrue);
    expect(reciteWordMatches('مالك', 'مَٰلِكِ'), isTrue);
    expect(reciteWordMatches('الصلاة', 'ٱلصَّلَوٰةَ'), isTrue);
    expect(reciteWordMatches('أحد', 'أَحَدٌ ۝'), isTrue);
    expect(reciteWordMatches('موسى', 'مُوسَىٰ'), isTrue);
    expect(reciteWordMatches('الحياة', 'ٱلْحَيَوٰةِ'), isTrue);
  });

  test('الكلمة الغلط ما تنقبل', () {
    expect(reciteWordMatches('قال', 'قُلْ'), isFalse);
    expect(reciteWordMatches('هي', 'هُوَ'), isFalse);
    expect(reciteWordMatches('الكافرين', 'ٱلْعَٰلَمِينَ'), isFalse);
    expect(reciteWordMatches('الواحد', 'أَحَدٌ'), isFalse);
    expect(reciteWordMatches('واحد', 'أَحَدٌ'), isFalse);
  });

  test('قراءة صحيحة كاملة', () {
    final r = matchRecitation(fatiha2, 'الحمد لله رب العالمين');
    expect(r.matched, 4);
    expect(r.wrong, 0);
  });

  test('الكلمة الغلط توقف الكتابة وتطلب الإعادة', () {
    final r = matchRecitation(ikhlas, 'قل هو الله واحد');
    expect(r.matched, 3); // قل هو الله بس
    expect(r.wrong, 1);
    // يعيد من مكانه
    final again = matchRecitation(ikhlas, 'أحد الله الصمد', start: 3);
    expect(again.matched, 6);
    expect(again.wrong, 0);
  });

  test('الاستعاذة والبسملة بالبداية ما تنحسب غلط', () {
    final r = matchRecitation(
      ikhlas,
      'أعوذ بالله من الشيطان الرجيم بسم الله الرحمن الرحيم قل هو الله أحد',
    );
    expect(r.basmala, 4);
    expect(r.matched, 4);
    expect(r.wrong, 0);
  });

  test('إذا رجع وكرر ما يضر', () {
    final r = matchRecitation(ikhlas, 'قل هو الله قل هو الله أحد');
    expect(r.matched, 4);
    expect(r.wrong, 0);
  });

  test('كلمتين مسموعات = كلمة وحدة بالمصحف', () {
    final r = matchRecitation(['يَٰٓأَيُّهَا', 'ٱلنَّاسُ'], 'يا أيها الناس');
    expect(r.matched, 2);
    expect(r.wrong, 0);
  });

  test('صدق الله العظيم بالنهاية ما تنحسب غلط', () {
    final r = matchRecitation(fatiha2, 'الحمد لله رب العالمين صدق الله العظيم');
    expect(r.matched, 4);
    expect(r.wrong, 0);
  });

  // ١.١٥.١: كلمات حقيقية من نموذج التسميع على تلاوة صحيحة (أحمد: «كلها تشكي
  // من الترتيل»): الهمزة على كرسيها والألف المقصورة اللي فوكها ألف صغيرة
  test('نموذج التسميع: الهمزة على الكرسي ما تنحسب غلط', () {
    expect(reciteWordMatches('اوليك', 'أُوْلَٰٓئِكَ'), isTrue);
    expect(reciteWordMatches('يوتكم', 'يُؤۡتِكُمۡ'), isTrue);
    expect(reciteWordMatches('دايره', 'دَآئِرَةُ'), isTrue);
    expect(reciteWordMatches('يومن', 'يُؤۡمِنۢ'), isTrue);
    expect(reciteWordMatches('اريكم', 'أَرَىٰكُمۡ'), isTrue);
    // والغلط الحقيقي يبقى غلط
    expect(reciteWordMatches('قال', 'قُلۡ'), isFalse);
    expect(reciteWordMatches('اوليا', 'أُوْلَٰٓئِكَ'), isFalse);
  });
}
