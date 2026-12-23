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
    expect(find.text('صح، بارك الله فيك'), findsOneWidget);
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
    expect(find.text('خلّصت ١ من ٣٠'), findsOneWidget);
    expect(find.textContaining('الشهادتان'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('lessons_reset')));
    await t.pumpAndSettle();
    expect(s.lessonsDone, isNotEmpty);
    await t.tap(find.text('إعادة الدروس من البداية').last);
    await t.pumpAndSettle();
    expect(s.lessonsDone, isEmpty);
    await t.binding.setSurfaceSize(null);
  });
}
