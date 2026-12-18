import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ملاحظة أحمد: صوت قراءة الأدعية مو حلو، فصار يكدر يختار صوت ثاني وطبقة أعمق
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('صوت قارئ الأذكار: الأساسي أول مرة، والاختيار ينحفظ', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    expect(s.dhikrTtsVoice, '');
    expect(s.dhikrTtsPitch, 1.0);
    await s.setDhikrTts(voice: 'ar-xa-x-ard-local', pitch: 0.8);
    final s2 = SettingsService(prefs);
    expect(s2.dhikrTtsVoice, 'ar-xa-x-ard-local');
    expect(s2.dhikrTtsPitch, 0.8);
    await s2.setDhikrTts(voice: '');
    expect(s2.dhikrTtsVoice, '');
    expect(s2.dhikrTtsPitch, 0.8);
  });
}
