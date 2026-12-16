import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/data/daily_duas.dart';
import 'package:aljoodi/models/city.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// اختبارات تتأكد إن المحتوى صحيح بعد أي تعديل.
/// شغّلها بالأمر:  flutter test
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  group('القرآن الكريم', () {
    test('رقم الآية العام للصوت آية بآية', () {
      expect(PlayerService.globalAyah(1, 1), 1);
      expect(PlayerService.globalAyah(2, 255), 262); // آية الكرسي
      expect(PlayerService.globalAyah(114, 6), 6236);
    });

    test('114 سورة و6236 آية و604 صفحة', () {
      expect(QuranService.surahs.length, 114);
      final total = QuranService.surahs.fold<int>(0, (a, s) => a + s.ayahCount);
      expect(total, 6236);
      expect(QuranService.totalPages, 604);
    });

    test('كل آية موجودة بصفحة وحدة بالضبط', () {
      final seen = <String>{};
      for (var p = 1; p <= QuranService.totalPages; p++) {
        for (final seg in QuranService.page(p)) {
          for (var a = seg.start; a <= seg.end; a++) {
            expect(
              seen.add('${seg.surah}:$a'),
              isTrue,
              reason: 'مكررة ${seg.surah}:$a',
            );
          }
        }
      }
      expect(seen.length, 6236);
    });

    test('بداية السور والأجزاء بالصفحات الصحيحة', () {
      expect(QuranService.firstPageOf(1), 1);
      expect(QuranService.firstPageOf(2), 2);
      expect(QuranService.firstPageOf(18), 293);
      expect(QuranService.firstPageOf(36), 440);
      expect(QuranService.firstPageOf(67), 562);
      expect(QuranService.juzOfPage(1), 1);
      expect(QuranService.juzOfPage(22), 2);
      expect(QuranService.juzOfPage(604), 30);
    });

    test('البحث باسم السورة ورقمها', () {
      expect(QuranService.search('الكهف').first.number, 18);
      expect(QuranService.search('كهف').first.number, 18);
      expect(QuranService.search('يس').any((s) => s.number == 36), isTrue);
      expect(QuranService.search('١١٢').first.number, 112);
      expect(QuranService.search('2').first.number, 2);
    });

    test('البسملة تنشال من أول آية بالعرض فقط', () {
      final raw = QuranService.verse(2, 1);
      final shown = QuranService.verse(2, 1, stripBasmala: true);
      expect(raw.startsWith(QuranService.basmala), isTrue);
      expect(shown.startsWith('بِسْمِ'), isFalse);
      // الفاتحة: البسملة آية بحد ذاتها، ما تنشال
      expect(
        QuranService.verse(1, 1, stripBasmala: true),
        QuranService.basmala,
      );
    });
  });

  group('الأدعية والأذكار', () {
    test('كل الأدعية اليومية تشير لآيات موجودة', () {
      for (final r in kDailyDuas) {
        final s = QuranService.surah(r.surah);
        expect(
          r.from >= 1 && r.to <= s.ayahCount && r.from <= r.to,
          isTrue,
          reason: '${r.surah}:${r.from}-${r.to}',
        );
      }
    });

    test('الدعاء يتغير من يوم ليوم', () {
      final a = duaForDate(DateTime(2026, 12, 13));
      final b = duaForDate(DateTime(2026, 12, 14));
      expect(identical(a, b), isFalse);
    });

    test('أقسام الأذكار بدون تكرار بالمعرّف', () {
      final ids = kAdhkar.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('التسبيح بعد الصلاة مقسّم خطوات: 33 ثم 33 ثم 33 ثم تمام المئة', () {
      for (final id in ['after_prayer', 'after_fajr_maghrib']) {
        final c = kAdhkar.firstWhere((c) => c.id == id);
        final counts = c.items.map((d) => d.count).toList();
        final i = counts.indexOf(33);
        expect(i, greaterThanOrEqualTo(0), reason: id);
        expect(counts.sublist(i, i + 3), [33, 33, 33], reason: id);
        expect(c.items[i + 3].count, 1, reason: id);
      }
    });

    test('كل الأذكار سليمة (نص أو آية، وعدد صحيح)', () {
      expect(kAdhkar.length, greaterThanOrEqualTo(4));
      for (final c in kAdhkar) {
        expect(c.items, isNotEmpty, reason: c.title);
        for (final d in [...c.items, ...c.more]) {
          expect(d.text != null || d.quran != null, isTrue);
          // كل ذكر لازم يبين مصدره
          expect(d.source, isNotNull, reason: d.text ?? c.title);
          expect(d.count, greaterThanOrEqualTo(1));
          final q = d.quran;
          if (q != null) {
            expect(q.to <= QuranService.surah(q.surah).ayahCount, isTrue);
          }
        }
      }
    });
  });

  group('مواقيت الصلاة', () {
    late SettingsService settings;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      settings = SettingsService(await SharedPreferences.getInstance());
    });

    test('بغداد: المواقيت مرتبة ومعقولة', () {
      final t = PrayerService.forDate(DateTime(2026, 12, 13), settings).times;
      final order = [
        PrayerName.fajr,
        PrayerName.sunrise,
        PrayerName.dhuhr,
        PrayerName.asr,
        PrayerName.maghrib,
        PrayerName.isha,
      ];
      for (var i = 1; i < order.length; i++) {
        expect(t[order[i]]!.isAfter(t[order[i - 1]]!), isTrue);
      }
      // الظهر ببغداد بالشتاء حوالي 12:00 ظهراً
      final dhuhr = t[PrayerName.dhuhr]!;
      expect(dhuhr.hour == 11 || dhuhr.hour == 12, isTrue);
      final fajr = t[PrayerName.fajr]!;
      expect(fajr.hour >= 4 && fajr.hour <= 6, isTrue);
    });

    test('كل المدن العراقية تنحسب بدون خطأ وبكل طرق الحساب', () async {
      for (var i = 0; i < kCities.length; i++) {
        await settings.setCity(i);
        for (final m in kCalcMethods) {
          await settings.setMethod(m.key);
          final t = PrayerService.forDate(
            DateTime(2026, 6, 21),
            settings,
          ).times;
          expect(t.length, 6);
        }
      }
    });

    test('القبلة من بغداد تقريباً جنوب غرب (حوالي 200 درجة)', () {
      final q = PrayerService.qiblaFor(kCities.first);
      expect(q, closeTo(200, 3));
    });

    test('الصلاة القادمة دائماً بالمستقبل', () {
      final n = PrayerService.next(settings);
      expect(n.time.isAfter(PrayerService.now()), isTrue);
      expect(n.prayer.isPrayer, isTrue);
    });
  });
}
