import 'package:aljoodi/utils/arabic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loose key ignores tashkeel, hamza and alef forms', () {
    final rahman = Arabic.looseKey('الرَّحْمَٰنِ الرَّحِيمِ');
    expect(rahman.contains(Arabic.looseKey('الرحمن')), isTrue);
    expect(rahman.contains(Arabic.looseKey('الرحمان')), isTrue);
    final insan = Arabic.looseKey('كَلَّا إِنَّ الْإِنْسَانَ لَيَطْغَىٰ');
    expect(insan.contains(Arabic.looseKey('ان الانسان')), isTrue);
    expect(insan.contains(Arabic.looseKey('إن الإنسان ليطغى')), isTrue);
    final salah = Arabic.looseKey('وَأَقِيمُوا الصَّلَاةَ وَآتُوا الزَّكَاةَ');
    expect(salah.contains(Arabic.looseKey('اقيموا الصلاه')), isTrue);
  });
}
