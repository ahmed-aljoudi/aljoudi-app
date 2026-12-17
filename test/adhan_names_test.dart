import 'package:flutter_test/flutter_test.dart';
import 'package:aljoodi/services/alert_sounds.dart';

void main() {
  test('muezzin name from "بصوت" in the title, Fajr detected', () {
    final r = AlertSounds.nameFromTags(
      title: 'أذان الفجر -بصوت محمد ناجى',
      artist: r'www.islamweb.net\إســــلام ويــب',
      fileName: 'fajr_mohammed_naji_islamweb',
    );
    expect(r.name, 'محمد ناجى');
    expect(r.fajr, isTrue);
  });

  test('Abdul Basit Fajr', () {
    final r = AlertSounds.nameFromTags(
      title: 'أذان الفجر1-بصوت الشيخ عبدالباسط عبد الصمد',
      artist: r'www.islamweb.net\إســــلام ويــب',
      fileName: 'x',
    );
    expect(r.name, 'الشيخ عبدالباسط عبد الصمد');
    expect(r.fajr, isTrue);
  });

  test('Nahawand adhan is not Fajr', () {
    final r = AlertSounds.nameFromTags(
      title: 'الأذان .نهاوند -بصوت الشيخ أحمد العاني',
      artist: r'www.islamweb.net\إســلام ويــب',
      fileName: 'x',
    );
    expect(r.name, 'الشيخ أحمد العاني');
    expect(r.fajr, isFalse);
  });

  test('no "بصوت": uses the artist', () {
    final r = AlertSounds.nameFromTags(
      title: '   أذان ,الحرم المكي ,مكة المكرمة ,السعودية      ',
      artist: 'محمد رمضان سعد',
      fileName: 'e9bb86af0d30 3',
    );
    expect(r.name, 'محمد رمضان سعد');
    expect(r.fajr, isFalse);
  });

  test('broken encoding falls back to the file name', () {
    final r = AlertSounds.nameFromTags(
      title: '',
      artist: 'ÃÐÇä ÈÕæÊ ÇáÔíÎ',
      fileName: 'adhan_low',
    );
    expect(r.name, 'adhan low');
  });

  test('extra spaces collapse', () {
    final r = AlertSounds.nameFromTags(
      artist: 'عبد الباسط  عبد الصمد',
      fileName: 'x',
    );
    expect(r.name, 'عبد الباسط عبد الصمد');
  });
}
