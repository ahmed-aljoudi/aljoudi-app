// أحمد ٣١ ك١: «كيف حال قلبك اليوم؟»: القائمة معتمدة كلها (٩ حالات).
// كل نص لازم يبقى حرفيًا مثل ما تطابق: من أذكار الجودي، أو من الدرر السنية
// (الستة اللي بالقائمة تحت). الزر بالرئيسية مطفّى بالأصل.
import 'dart:io';

import 'package:aljoodi/data/heart_states.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/heart_screen.dart';
import 'package:aljoodi/screens/settings/home_customize_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// الأحاديث اللي تطابقت بالدرر السنية حرفيًا (٣١ ك١) وما موجودة بأذكارنا
const _dorar = {
  'ما يُصيبُ المُسلِمَ مِن نَصَبٍ ولا وصَبٍ، ولا هَمٍّ ولا حُزنٍ، ولا أذًى ولا غَمٍّ، حتَّى الشَّوكةِ يُشاكُها، إلَّا كَفَّرَ اللهُ بها مِن خَطاياه.',
  'إنَّ اللَّهَ لا يُعَذِّبُ بدَمعِ العَينِ، ولا بحُزنِ القَلبِ، ولَكِن يُعَذِّبُ بهذا، وأشارَ إلى لسانِه، أو يَرحَمُ.',
  'لو أنَّكُم توكَّلْتُم على اللهِ حَقَّ توكُّلِه لَرَزَقَكُم كما يَرزُقُ الطَّيْرَ؛ تَغدُو خِماصًا وتَروحُ بِطانًا.',
  'ما مِن مُصيبةٍ تُصيبُ المُسلِمَ إلَّا كَفَّرَ اللهُ بها عنه، حتَّى الشَّوكةِ يُشاكُها.',
  'ليس الشَّديدُ بالصُّرَعةِ، إنَّما الشَّديدُ الذي يَملِكُ نَفسَه عِندَ الغَضَبِ.',
  'لَلَّه أشَدُّ فرَحًا بتَوبةِ عَبدِه مِن أحَدِكُم إذا استَيقَظَ على بَعيرِه، قد أضَلَّه بأرضِ فلاةٍ.',
  'عَجَبًا لأمرِ المُؤمِنِ، إنَّ أمرَه كُلَّه خَيرٌ، وليسَ ذاك لأحَدٍ إلَّا للمُؤمِنِ، إن أصابَتْه سَرَّاءُ شَكَرَ فكانَ خَيرًا له، وإن أصابَتْه ضَرَّاءُ صَبَرَ فكانَ خَيرًا له.',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(QuranService.load);

  test('9 states, every text verified, every ayah real', () {
    expect(kHeartStates.length, 9);
    final data = Directory('lib/data')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.contains('heart'))
        .map((f) => f.readAsStringSync())
        .join();
    for (final st in kHeartStates) {
      expect(st.ayat.length, 3, reason: st.id);
      for (final (s, a) in st.ayat) {
        expect(QuranService.verse(s, a), isNotEmpty);
      }
      for (final t in [...st.duas, ...st.hadith]) {
        expect(
          data.contains(t.text) || _dorar.contains(t.text),
          isTrue,
          reason: '${st.id}: ${t.text}',
        );
        expect(t.source, isNotEmpty);
      }
    }
  });

  test('strings in every language', () {
    for (final l in kLanguages) {
      for (final k in [
        'heart_title',
        'heart_switch_hint',
        'heart_ayat',
        'heart_duas',
        'heart_hadith',
        'heart_part_of',
        'heart_sources',
        for (final st in kHeartStates) 'heart_${st.id}',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
    }
  });

  Widget app(SettingsService s, Widget child) => AppScope(
    settings: s,
    child: MaterialApp(
      theme: AppTheme.light(font: AppTheme.fontFor('ar')),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    ),
  );

  testWidgets('on by default (أحمد: «كلهم يطلعون»); switch in home customize', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.heartOn, isTrue);
    await t.pumpWidget(app(s, const HomeCustomizeScreen()));
    final sw = find.byKey(const ValueKey('home_card_heart'));
    await t.scrollUntilVisible(sw, 200);
    await t.tap(sw);
    await t.pump();
    expect(s.heartOn, isFalse, reason: 'اللي ما يريده يشيله');
    await t.tap(sw);
    await t.pump();
    expect(s.heartOn, isTrue);
  });

  testWidgets('pick a state shows its ayat', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.pumpWidget(app(s, const HeartScreen()));
    expect(find.byKey(const ValueKey('heart_ayah_94:5')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('heart_angry')));
    await t.pump();
    expect(find.byKey(const ValueKey('heart_ayah_3:134')), findsOneWidget);
    expect(find.byKey(const ValueKey('heart_ayah_94:5')), findsNothing);
  });
}
