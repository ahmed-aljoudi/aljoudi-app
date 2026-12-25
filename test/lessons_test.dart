import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/screens/lessons/lessons_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// «دروس الجودي»: ٣٠ درس، آية من المصحف، و٣ أسئلة لكل درس
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  Future<SettingsService> settings() async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  test('٣٠ درس سليمة: آية موجودة و٣ أسئلة بجواب صحيح', () async {
    final all = await Lessons.load();
    expect(all, hasLength(30));
    expect(all.map((l) => l.id).toSet(), hasLength(30));
    for (final l in all) {
      expect(Lessons.sections, contains(l.section));
      expect(l.body, hasLength(2));
      final n = QuranService.surah(l.surah).verses.length;
      expect(l.ayah, inInclusiveRange(1, n), reason: l.title);
      expect(QuranService.display(l.surah, l.ayah), isNotEmpty);
      expect(l.questions, hasLength(3), reason: l.title);
      for (final q in l.questions) {
        expect(q.options, hasLength(3));
        expect(q.options.toSet(), hasLength(3), reason: q.q);
        expect(q.answer, inInclusiveRange(0, 2));
      }
      // بدون أحاديث بلا مصدر وبدون ذكر أي مذهب
      final text = [l.title, ...l.body].join(' ');
      for (final w in ['سني', 'شيعي', 'مذهب', 'قال رسول الله']) {
        expect(text.contains(w), isFalse, reason: '${l.title}: $w');
      }
    }
    expect(kHomeTiles.where((t) => t.id == 'lessons'), hasLength(1));
  });

  testWidgets('الدرس: الجواب يبين صح أو غلط، وبعد الثلاثة ينعلّم مخلّص', (
    t,
  ) async {
    final s = await settings();
    final all = await t.runAsync(Lessons.load);
    final l = all!.first;
    await t.binding.setSurfaceSize(const Size(412, 2600));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(home: LessonScreen(lesson: l)),
      ),
    );
    await t.pump();
    expect(find.byKey(const ValueKey('lesson_ayah')), findsOneWidget);
    // سؤال ١ صح، سؤال ٢ غلط، سؤال ٣ صح
    await t.tap(find.byKey(const ValueKey('lesson_q0_o0')));
    await t.pump();
    expect(find.text('صحيح، بارك الله فيك'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('lesson_q1_o1')));
    await t.pump();
    expect(find.textContaining('الجواب الصحيح'), findsOneWidget);
    expect(s.lessonsDone.contains(l.id), isFalse);
    await t.tap(find.byKey(const ValueKey('lesson_q2_o0')));
    await t.pumpAndSettle();
    expect(s.lessonsDone.contains(l.id), isTrue);
    expect(find.byKey(const ValueKey('lesson_done')), findsOneWidget);
    await t.binding.setSurfaceSize(null);
  });

  testWidgets('القائمة: التقدّم والدرس الجاي، والإعادة تحتاج تأكيد', (t) async {
    final s = await settings();
    await s.setLessonDone(1);
    await t.runAsync(Lessons.load);
    await t.binding.setSurfaceSize(const Size(412, 4000));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: const MaterialApp(home: LessonsScreen()),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('أنهيت ١ من ٣٠'), findsOneWidget);
    expect(find.textContaining('الشهادتان'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('lessons_reset')));
    await t.pumpAndSettle();
    expect(s.lessonsDone, isNotEmpty);
    await t.tap(find.text('إعادة الدروس من البداية').last);
    await t.pumpAndSettle();
    expect(s.lessonsDone, isEmpty);
    await t.binding.setSurfaceSize(null);
  });

  test('1.14.1: إصلاحات الدروس (البسملة، المراجع، السنة، السؤال)', () async {
    final all = await Lessons.load();
    final by = {for (final l in all) l.id: l};
    // الآيات اللي بأول السورة ما تنعرض وياها البسملة
    for (final id in [2, 16, 21, 22, 23, 25, 26]) {
      final l = by[id]!;
      expect(l.ayah, 1);
      expect(
        QuranService.display(l.surah, l.ayah, stripBasmala: true),
        isNot(startsWith('بِسْمِ')),
        reason: l.title,
      );
    }
    expect([by[8]!.surah, by[8]!.ayah], [11, 37]);
    expect(by[8]!.refs, contains('العنكبوت 14'));
    expect(by[12]!.refs, contains('البقرة 251'));
    expect(by[22]!.refs, isNot(contains('الفتح 27')));
    expect(by[22]!.refs, contains('الإسراء 81'));
    expect(by[23]!.title, 'سورة النبأ');
    for (final l in all) {
      expect(l.refs.contains('سبإ') || l.refs.contains('النبإ'), isFalse);
    }
    expect(by[1]!.hadith, contains('البخاري 8'));
    expect(by[3]!.hadith, contains('البخاري 349'));
    expect(by[6]!.hadith, contains('مسلم 8'));
    expect(by[3]!.questions[2].q, 'ما الذي يُشترط قبل الصلاة؟');
    expect(by[3]!.questions[2].options, isNot(contains('النوم')));
  });

  testWidgets('1.14.1: الدرس يعرض مرجع السنة تحت المواضع', (t) async {
    final s = await settings();
    final all = await t.runAsync(Lessons.load);
    final l = all!.firstWhere((l) => l.id == 2);
    final one = all.firstWhere((l) => l.id == 1);
    await t.binding.setSurfaceSize(const Size(412, 2600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(home: LessonScreen(lesson: l)),
      ),
    );
    await t.pump();
    expect(find.textContaining('﴿بِسْمِ'), findsNothing);
    expect(find.byKey(const Key('lesson_hadith')), findsNothing);
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(home: LessonScreen(lesson: one)),
      ),
    );
    await t.pump();
    expect(find.byKey(const Key('lesson_hadith')), findsOneWidget);
    expect(find.textContaining('البخاري ٨'), findsOneWidget);
  });
}
