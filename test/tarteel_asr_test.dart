import 'dart:io';
import 'dart:typed_data';

import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/recite_matcher.dart';
import 'package:aljoodi/services/tarteel_asr/fbank.dart';
import 'package:flutter_test/flutter_test.dart';

/// نموذج الترتيل الجديد quran-asr-tiny (MIT): مدخله لازم يطابق اللي
/// يحسبه sherpa-onnx بالضبط، وإلا يسمع غلط. الملفات من صوت حقيقي (غافر ٢٦)
/// حسبناها بنفس طريقة features.py الأصلية وتأكدنا إنها تطلّع نفس كلام sherpa.
void main() {
  test('مرشّحات ميل نفس الأصل (فرق صغير جدًا)', () {
    final pcm = File('test/fixtures/asr_clip.f32').readAsBytesSync();
    final ref = File('test/fixtures/asr_fbank.f32').readAsBytesSync();
    final x = Float32List.view(pcm.buffer, pcm.offsetInBytes, pcm.length ~/ 4);
    final want = Float32List.view(
      ref.buffer,
      ref.offsetInBytes,
      ref.length ~/ 4,
    );
    final got = asrFbank(x);
    expect(got.length, want.length);
    expect(asrFrames(x.length) * asrBins, want.length);
    var maxDiff = 0.0;
    for (var i = 0; i < got.length; i++) {
      final d = (got[i] - want[i]).abs();
      if (d > maxDiff) maxDiff = d;
    }
    expect(maxDiff, lessThan(1e-2), reason: 'max diff $maxDiff');
  });

  test('فك CTC: الفراغ يفصل والمكرر ينضم', () {
    List<double> frame(int c) => [
      for (var k = 0; k < asrTokens.length; k++) k == c ? 0.0 : -9.0,
    ];
    // ق ق _ ل ▁ ه و
    final lp = [
      ...frame(22),
      ...frame(22),
      ...frame(0),
      ...frame(24),
      ...frame(30),
      ...frame(27),
      ...frame(28),
    ];
    expect(asrDecode(lp, 7), 'قل هو');
  });

  test(
    'كلام النموذج الحقيقي (غافر ٢٦ من تسجيل أحمد) يطابق كلمات المصحف',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await QuranService.load();
      // هذا اللي طلّعه النموذج نفسه من التسجيل (حسبناه بـ onnxruntime)
      const heard =
          'وقال فرعون ذروني اقتل موسي وليدع ربه اني اخاف ان يبدل دينكم او ان يظهر في الارض الفساد';
      final words = QuranService.verse(40, 26).split(' ');
      final got = reciteTokens(heard);
      var j = 0;
      for (final w in got) {
        expect(
          reciteWordMatches(w, words[j]),
          isTrue,
          reason: '$w ≠ ${words[j]}',
        );
        j++;
      }
      expect(j, words.length);
    },
  );
}
