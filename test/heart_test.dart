// أحمد ٣١ ك١: «كيف حال قلبك اليوم؟»: القائمة معتمدة كلها (٩ حالات).
// كل نص لازم يبقى حرفيًا مثل ما تطابق: من أذكار الجودي، أو من الدرر السنية
// (الستة اللي بالقائمة تحت). الزر بالرئيسية مطفّى بالأصل.
import 'dart:io';

import 'package:aljoodi/data/heart_states.dart';
import 'package:aljoodi/data/wish_states.dart';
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

/// الأحاديث المضافة (٣١ ك١، «اي ضيفها»): منقولة حرفيًا من «موسوعة الأحاديث النبوية»
/// بصفحاتها (islamenc.com)، كلها صحيحة أو حسنة
const _enc = {
  'https://islamenc.com/ar/enc/101/card/7943':
      'إِنَّ رَبَّكُمْ حَيِيٌّ كَرِيمٌ، يَسْتَحْيِي مِنْ عَبْدِهِ إِذَا رَفَعَ يَدَيْهِ إِلَيْهِ أَنْ يَرُدَّهُمَا صِفْرًا',
  'https://islamenc.com/ar/enc/101/card/8693':
      'يَا غُلَامِ! إنِّي أُعَلِّمُك كَلِمَاتٍ: احْفَظِ اللَّهَ يَحْفَظْكَ، احْفَظِ الله تَجِدْهُ تُجَاهَكَ، إذَا سَأَلْتَ فَاسْأَلِ اللهَ، وَإِذَا اسْتَعَنْتَ فَاسْتَعِنْ بِاَللهِ، وَاعْلَمْ أَنَّ الأُمَّةَ لَوْ اجْتَمَعَتْ عَلَى أَنْ يَنْفَعُوكَ بِشَيْءٍ لَمْ يَنْفَعُوكَ إلَّا بِشَيْءٍ قَدْ كَتَبَهُ اللَّهُ لَكَ، وَإِنِ اجْتَمَعُوا عَلَى أَنْ يَضُرُّوكَ بِشَيْءٍ لَمْ يَضُرُّوكَ إلَّا بِشَيْءٍ قَدْ كَتَبَهُ اللَّهُ عَلَيْكَ؛ رُفِعَتِ الأَقْلَامُ، وَجَفَّتِ الصُّحُفُ',
  'https://islamenc.com/ar/enc/101/card/8551':
      'مَنْ نَزَلَ مَنْزِلًا ثُمَّ قَالَ: أَعُوذُ بِكَلِمَاتِ اللهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ، لَمْ يَضُرَّهُ شَيْءٌ حَتَّى يَرْتَحِلَ مِنْ مَنْزِلِهِ ذَلِكَ',
  'https://islamenc.com/ar/enc/101/card/8469':
      'لَا يَمُوتَنَّ أَحَدُكُمْ إِلَّا وَهُوَ يُحْسِنُ بِاللهِ الظَّنَّ',
  'https://islamenc.com/ar/enc/101/card/8694':
      'مَا يَزَالُ البَلاَءُ بِالمُؤْمِنِ وَالمُؤْمِنَةِ فِي نَفْسِهِ وَوَلَدِهِ وَمَالِهِ حَتَّى يَلْقَى اللَّهَ وَمَا عَلَيْهِ خَطِيئَةٌ',
  'https://islamenc.com/ar/enc/101/card/8213':
      'عَجَبًا لِأَمْرِ الْمُؤْمِنِ، إِنَّ أَمْرَهُ كُلَّهُ خَيْرٌ، وَلَيْسَ ذَاكَ لِأَحَدٍ إِلَّا لِلْمُؤْمِنِ، إِنْ أَصَابَتْهُ سَرَّاءُ شَكَرَ، فَكَانَ خَيْرًا لَهُ، وَإِنْ أَصَابَتْهُ ضَرَّاءُ صَبَرَ، فَكَانَ خَيْرًا لَهُ',
  'https://islamenc.com/ar/enc/101/card/8726':
      'مَنْ أَحَبَّ أَنْ يُبْسَطَ لَهُ فِي رِزْقِهِ، وَيُنْسَأَ لَهُ فِي أَثَرِهِ، فَلْيَصِلْ رَحِمَهُ',
  'https://islamenc.com/ar/enc/101/card/8636':
      'مَنْ عَادَ مَرِيضًا، لَمْ يَحْضُرْ أَجَلُهُ فَقَالَ عِنْدَهُ سَبْعَ مِرَارٍ: أَسْأَلُ اللَّهَ الْعَظِيمَ رَبَّ الْعَرْشِ الْعَظِيمِ أَنْ يَشْفِيَكَ، إِلَّا عَافَاهُ اللَّهُ مِنْ ذَلِكَ الْمَرَضِ',
  'https://islamenc.com/ar/enc/101/card/8511':
      'إِنِّي لَأَعْلَمُ كَلِمَةً لَوْ قَالَهَا ذَهَبَ عَنْهُ مَا يَجِدُ، لَوْ قَالَ: أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ، ذَهَبَ عَنْهُ مَا يَجِدُ',
  'https://islamenc.com/ar/enc/101/card/8197':
      'إِنَّ فِيكَ خَصْلَتَيْنِ يُحِبُّهُمَا اللهُ: الْحِلْمُ، وَالْأَنَاةُ',
  'https://islamenc.com/ar/enc/101/card/8099':
      'الْمُؤْمِنُ الْقَوِيُّ، خَيْرٌ وَأَحَبُّ إِلَى اللهِ مِنَ الْمُؤْمِنِ الضَّعِيفِ، وَفِي كُلٍّ خَيْرٌ، احْرِصْ عَلَى مَا يَنْفَعُكَ، وَاسْتَعِنْ بِاللهِ وَلَا تَعْجَزْ، وَإِنْ أَصَابَكَ شَيْءٌ، فَلَا تَقُلْ لَوْ أَنِّي فَعَلْتُ كَانَ كَذَا وَكَذَا، وَلَكِنْ قُلْ قَدَرُ اللهِ وَمَا شَاءَ فَعَلَ، فَإِنَّ (لَوْ) تَفْتَحُ عَمَلَ الشَّيْطَانِ',
  'https://islamenc.com/ar/enc/101/card/8000':
      'نِعْمَتَانِ مَغْبُونٌ فِيهِمَا كَثِيرٌ مِنَ النَّاسِ: الصِّحَّةُ وَالفَرَاغُ',
  'https://islamenc.com/ar/enc/101/card/8743':
      'إِنَّ الدِّينَ يُسْرٌ، وَلَنْ يُشَادَّ الدِّينَ أَحَدٌ إِلَّا غَلَبَهُ، فَسَدِّدُوا وَقَارِبُوا، وَأَبْشِرُوا، وَاسْتَعِينُوا بِالْغَدْوَةِ وَالرَّوْحَةِ وَشَيْءٍ مِنَ الدُّلْجَةِ',
  'https://islamenc.com/ar/enc/101/card/8280':
      'أَذْنَبَ عَبْدٌ ذَنْبًا، فَقَالَ: اللَّهُمَّ اغْفِرْ لِي ذَنْبِي، فَقَالَ تَبَارَكَ وَتَعَالَى: أَذْنَبَ عَبْدِي ذَنْبًا، فَعَلِمَ أَنَّ لَهُ رَبًّا يَغْفِرُ الذَّنْبَ، وَيَأْخُذُ بِالذَّنْبِ، ثُمَّ عَادَ فَأَذْنَبَ، فَقَالَ: أَيْ رَبِّ اغْفِرْ لِي ذَنْبِي، فَقَالَ تَبَارَكَ وَتَعَالَى: عَبْدِي أَذْنَبَ ذَنْبًا، فَعَلِمَ أَنَّ لَهُ رَبًّا يَغْفِرُ الذَّنْبَ، وَيَأْخُذُ بِالذَّنْبِ، ثُمَّ عَادَ فَأَذْنَبَ، فَقَالَ: أَيْ رَبِّ اغْفِرْ لِي ذَنْبِي، فَقَالَ تَبَارَكَ وَتَعَالَى: أَذْنَبَ عَبْدِي ذَنْبًا، فَعَلِمَ أَنَّ لَهُ رَبًّا يَغْفِرُ الذَّنْبَ، وَيَأْخُذُ بِالذَّنْبِ، اعْمَلْ مَا شِئْتَ فَقَدْ غَفَرْتُ لَكَ',
  'https://islamenc.com/ar/enc/101/card/7995':
      'قَالَ اللَّهُ تَبَارَكَ وَتَعَالَى: يَا ابْنَ آدَمَ إِنَّكَ مَا دَعَوْتَنِي وَرَجَوْتَنِي غَفَرْتُ لَكَ عَلَى مَا كَانَ فِيكَ وَلاَ أُبَالِي، يَا ابْنَ آدَمَ لَوْ بَلَغَتْ ذُنُوبُكَ عَنَانَ السَّمَاءِ ثُمَّ اسْتَغْفَرْتَنِي غَفَرْتُ لَكَ، وَلاَ أُبَالِي، يَا ابْنَ آدَمَ إِنَّكَ لَوْ أَتَيْتَنِي بِقُرَابِ الأَرْضِ خَطَايَا ثُمَّ لَقِيتَنِي لاَ تُشْرِكُ بِي شَيْئًا لأَتَيْتُكَ بِقُرَابِهَا مَغْفِرَةً',
  'https://islamenc.com/ar/enc/101/card/8327':
      'إِنَّ اللهَ لَيَرْضَى عَنِ الْعَبْدِ أَنْ يَأْكُلَ الْأَكْلَةَ فَيَحْمَدَهُ عَلَيْهَا، أَوْ يَشْرَبَ الشَّرْبَةَ فَيَحْمَدَهُ عَلَيْهَا',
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
      expect(st.ayat.length, 6, reason: st.id);
      expect(st.ayat.toSet().length, 6, reason: '${st.id} بدون تكرار');
      expect(st.duas.length, greaterThanOrEqualTo(2), reason: st.id);
      expect(st.hadith, isNotEmpty, reason: st.id);
      for (final (s, a) in st.ayat) {
        expect(QuranService.verse(s, a), isNotEmpty);
      }
      for (final t in [...st.duas, ...st.hadith]) {
        if (t.url != null) {
          expect(_enc[t.url], t.text, reason: '${st.id}: ${t.url}');
          expect(t.url, startsWith('https://islamenc.com/ar/enc/101/card/'));
          expect(t.source, contains('موسوعة الأحاديث النبوية'));
        } else {
          expect(
            data.contains(t.text) || _dorar.contains(t.text),
            isTrue,
            reason: '${st.id}: ${t.text}',
          );
        }
        if (t.url != null) {
          expect(t.source, contains(RegExp('[٠-٩]')), reason: 'رقم: ${t.text}');
        }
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
        'heart_enc_source',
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

  testWidgets('الحالات مربعات؛ من يدوس حالة تنفتح صفحتها بآياتها', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.pumpWidget(app(s, const HeartScreen()));
    for (final st in kHeartStates) {
      expect(find.byKey(ValueKey('heart_${st.id}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('heart_ayah_94:5')), findsNothing);
    await t.tap(find.byKey(const ValueKey('heart_angry')));
    await t.pumpAndSettle();
    expect(find.byType(HeartStateScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('heart_ayah_3:134')), findsOneWidget);
    expect(find.byKey(const ValueKey('heart_ayah_94:5')), findsNothing);
  });

  testWidgets(
    'صفحة الحالة وحدة: آيات ثم أدعية وأذكار ثم أحاديث، بدون أقسام تختار منها',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      final s = SettingsService(await SharedPreferences.getInstance());
      await t.pumpWidget(app(s, const HeartStateScreen(index: 0)));
      expect(find.byKey(const ValueKey('heart_tab_1')), findsNothing);
      expect(find.byKey(const ValueKey('heart_head_ayat')), findsOneWidget);
      expect(find.byKey(const ValueKey('heart_ayah_94:5')), findsOneWidget);
      // الترتيب بالنزول فقط: الآيات، بعدها الأدعية والأذكار، بعدها الأحاديث
      final duasHead = find.byKey(const ValueKey('heart_head_duas'));
      await t.scrollUntilVisible(duasHead, 300);
      final dua = find.textContaining('مِنَ الْهَمِّ وَالْحَزَنِ');
      await t.scrollUntilVisible(dua, 300);
      expect(dua, findsOneWidget);
      final hadHead = find.byKey(const ValueKey('heart_head_hadith'));
      await t.scrollUntilVisible(hadHead, 300);
      expect(find.byKey(const ValueKey('heart_ayah_94:5')), findsNothing);
      final src = find.byKey(
        const ValueKey('heart_src_https://islamenc.com/ar/enc/101/card/7943'),
      );
      await t.scrollUntilVisible(src, 300);
      expect(src, findsOneWidget);
    },
  );

  test('كل حالة بيها آيات وأدعية وأحاديث', () {
    for (final st in kHeartStates) {
      expect(st.ayat, isNotEmpty, reason: st.id);
      expect(st.duas, isNotEmpty, reason: st.id);
      expect(st.hadith, isNotEmpty, reason: st.id);
      expect(HeartScreen.icons.containsKey(st.id), isTrue, reason: st.id);
    }
  });

  test(
    '«ماذا تتمنى من الله اليوم؟»: كل حاجة بيها آيات وأدعية وأحاديث وأيقونة',
    () {
      expect(kWishStates.length, 21);
      final ids = <String>{};
      for (final st in kWishStates) {
        expect(ids.add(st.id), isTrue, reason: 'مكررة ${st.id}');
        expect(st.ayat.length, greaterThanOrEqualTo(3), reason: st.id);
        expect(st.duas, isNotEmpty, reason: st.id);
        expect(st.hadith, isNotEmpty, reason: st.id);
        expect(HeartScreen.wishIcons.containsKey(st.id), isTrue, reason: st.id);
        for (final (s, a) in st.ayat) {
          expect(
            QuranService.verse(s, a),
            isNotEmpty,
            reason: '${st.id} $s:$a',
          );
        }
        // دعاء من القرآن: نصه حرفيًا من مصحف الجودي (مثل ما يطلع بالشاشة)
        for (final h in st.duas) {
          final m = RegExp(r'سورة (\S+): (\S+)').firstMatch(h.source);
          if (m == null) continue;
          final text = h.text.replaceAll(RegExp(r'[.،]$'), '');
          final all = [
            for (var su = 1; su <= 114; su++)
              for (var a = 1; a <= QuranService.surah(su).ayahCount; a++)
                if (QuranService.joinMarks(
                  QuranService.verse(su, a),
                ).contains(text))
                  '$su:$a',
          ];
          expect(all, isNotEmpty, reason: '${st.id}: ${h.source}');
        }
        for (final h in [...st.duas, ...st.hadith]) {
          expect(h.source, isNotEmpty, reason: h.text);
          if (h.url != null) {
            expect(h.url, startsWith('https://islamenc.com/ar/enc/101/card/'));
            expect(h.source, contains('موسوعة الأحاديث النبوية'));
          }
        }
      }
    },
  );

  testWidgets(
    'مستطيل الرئيسية بي الاثنين، و«ماذا تتمنى» تفتح حاجاتها وصفحتها',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      final s = SettingsService(await SharedPreferences.getInstance());
      var wish = 0;
      await t.pumpWidget(
        app(s, HeartHomeButton(onTap: () {}, onWish: () => wish++)),
      );
      expect(find.byKey(const ValueKey('home_heart')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('home_wish')));
      expect(wish, 1);
      await t.pumpWidget(app(s, const HeartScreen(wishes: true)));
      for (final st in kWishStates.take(6)) {
        expect(find.byKey(ValueKey('wish_${st.id}')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('heart_worried')), findsNothing);
      await t.tap(find.byKey(const ValueKey('wish_nar')));
      await t.pumpAndSettle();
      expect(find.byType(HeartStateScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('heart_ayah_3:185')), findsOneWidget);
    },
  );
}
