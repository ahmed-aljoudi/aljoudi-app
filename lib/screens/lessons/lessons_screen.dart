import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// سؤال اختيار من متعدد
class LessonQuestion {
  const LessonQuestion(this.q, this.options, this.answer);
  final String q;
  final List<String> options;
  final int answer;
}

/// درس قصير من «دروس الجودي»
class Lesson {
  const Lesson({
    required this.id,
    required this.section,
    required this.title,
    required this.body,
    required this.surah,
    required this.ayah,
    required this.refs,
    required this.questions,
    this.hadith,
  });
  final int id;
  final String section;
  final String title;
  final List<String> body;
  final int surah;
  final int ayah;
  final String refs;
  final List<LessonQuestion> questions;

  /// مرجع من السنة (رواه البخاري ٨ ...): بس اللي تأكدنا منه على صفحته
  final String? hadith;
}

/// الدروس من ملف التطبيق (عربي، والآيات تنقرا من نص المصحف نفسه)
class Lessons {
  Lessons._();
  static const sections = ['arkan', 'prophets', 'seerah', 'surahs'];
  static List<Lesson>? _all;

  static Future<List<Lesson>> load() async {
    final cached = _all;
    if (cached != null) return cached;
    final raw =
        jsonDecode(await rootBundle.loadString('assets/data/lessons_ar.json'))
            as Map;
    final out = [
      for (final m in (raw['lessons'] as List).cast<Map>())
        Lesson(
          id: (m['id'] as num).toInt(),
          section: m['section'] as String,
          title: m['title'] as String,
          body: (m['body'] as List).cast<String>(),
          surah: ((m['ayah'] as List)[0] as num).toInt(),
          ayah: ((m['ayah'] as List)[1] as num).toInt(),
          refs: m['refs'] as String,
          hadith: m['hadith'] as String?,
          questions: [
            for (final q in (m['questions'] as List).cast<Map>())
              LessonQuestion(
                q['q'] as String,
                (q['options'] as List).cast<String>(),
                (q['answer'] as num).toInt(),
              ),
          ],
        ),
    ];
    _all = out;
    return out;
  }

  /// ترتيب الاختيارات يتغيّر من سؤال لسؤال (ثابت لنفس السؤال)
  static List<int> order(int lessonId, int qIndex, int n) {
    final shift = (lessonId * 7 + qIndex * 3) % n;
    return [for (var i = 0; i < n; i++) (i + shift) % n];
  }
}

/// قائمة «دروس الجودي»: الأقسام والدروس والتقدّم
class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  late final Future<List<Lesson>> _future = Lessons.load();

  void _open(Lesson l) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => LessonScreen(lesson: l)));

  Future<void> _reset(SettingsService s) async {
    final ok = await confirmAction(
      context,
      title: context.tr('lessons_reset'),
      message: context.tr('lessons_reset_msg'),
      confirmLabel: context.tr('lessons_reset'),
    );
    if (ok) await s.resetLessons();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('lessons_title'))),
      body: FutureBuilder<List<Lesson>>(
        future: _future,
        builder: (context, snap) {
          final all = snap.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final done = s.lessonsDone;
          final next = all.where((l) => !done.contains(l.id)).firstOrNull;
          final n = all.where((l) => done.contains(l.id)).length;
          return ListView(
            key: const ValueKey('lessons_list'),
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Card(
                margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('lessons_hint'),
                        style: const TextStyle(fontSize: 17),
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: all.isEmpty ? 0 : n / all.length,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.tr('lessons_progress', {
                          'n': context.num(n),
                          't': context.num(all.length),
                        }),
                        style: TextStyle(color: AppColors.textSoft),
                      ),
                      const SizedBox(height: 10),
                      if (next != null)
                        FilledButton.icon(
                          key: const ValueKey('lessons_next'),
                          onPressed: () => _open(next),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            '${context.tr('lessons_next')}: ${next.title}',
                          ),
                        )
                      else
                        Text(
                          context.tr('lessons_done_all'),
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              for (final sec in Lessons.sections) ...[
                SectionTitle(context.tr('lessons_sec_$sec')),
                for (final l in all.where((l) => l.section == sec))
                  ListTile(
                    key: ValueKey('lesson_${l.id}'),
                    leading: CircleAvatar(
                      backgroundColor: done.contains(l.id)
                          ? AppColors.primary
                          : AppColors.primarySoft,
                      child: done.contains(l.id)
                          ? const Icon(Icons.check, color: Colors.white)
                          : Text(context.num(l.id)),
                    ),
                    title: Text(l.title, style: const TextStyle(fontSize: 17)),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => _open(l),
                  ),
              ],
              if (n > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
                  child: TextButton.icon(
                    key: const ValueKey('lessons_reset'),
                    onPressed: () => _reset(s),
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: Text(context.tr('lessons_reset')),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                child: Text(
                  context.tr('lessons_source'),
                  style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// الدرس نفسه: سطرين، آية من المصحف، و٣ أسئلة
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.lesson});
  final Lesson lesson;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  /// الجواب المختار لكل سؤال (رقمه بالاختيارات الأصلية)
  final Map<int, int> _picked = {};

  Future<void> _pick(int q, int option) async {
    if (_picked.containsKey(q)) return;
    setState(() => _picked[q] = option);
    final l = widget.lesson;
    if (_picked.length == l.questions.length) {
      await AppScope.read(context).setLessonDone(l.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lesson;
    final s = AppScope.of(context);
    final done = s.lessonsDone.contains(l.id);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(l.title)),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            for (final b in l.body)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  b,
                  style: const TextStyle(fontSize: 19, height: 1.7),
                ),
              ),
            Card(
              key: const ValueKey('lesson_ayah'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.tr('lessons_ayah'),
                      style: TextStyle(color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      // البسملة مو من الآية (أول آية بالسورة)، ما تنعرض داخل القوسين
                      '﴿${QuranService.display(l.surah, l.ayah, stripBasmala: true)}﴾',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.quranFont,
                        fontFamilyFallback: AppTheme.quranFallback,
                        fontSize: 24,
                        height: 1.9,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${context.surahName(l.surah, QuranService.surah(l.surah).name)} '
                      '${context.num(l.ayah)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.tr('lessons_refs', {'r': context.num(l.refs)}),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ),
            if (l.hadith != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  context.tr('lessons_hadith', {'h': context.num(l.hadith!)}),
                  key: const Key('lesson_hadith'),
                  style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                ),
              ),
            const SizedBox(height: 14),
            Text(
              context.tr('lessons_quiz'),
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
            for (var qi = 0; qi < l.questions.length; qi++)
              _question(context, l, qi),
            if (done)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      context.tr('lessons_done'),
                      key: const ValueKey('lesson_done'),
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _question(BuildContext context, Lesson l, int qi) {
    final q = l.questions[qi];
    final picked = _picked[qi];
    final order = Lessons.order(l.id, qi, q.options.length);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${context.num(qi + 1)}) ${q.q}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          for (final o in order)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: OutlinedButton(
                key: ValueKey('lesson_q${qi}_o$o'),
                style: OutlinedButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  backgroundColor: picked == null
                      ? null
                      : o == q.answer
                      ? Colors.green.withValues(alpha: 0.15)
                      : o == picked
                      ? Colors.red.withValues(alpha: 0.12)
                      : null,
                ),
                onPressed: picked == null ? () => _pick(qi, o) : null,
                child: Text(q.options[o], style: const TextStyle(fontSize: 17)),
              ),
            ),
          if (picked != null)
            Text(
              picked == q.answer
                  ? context.tr('lessons_right')
                  : context.tr('lessons_wrong', {'a': q.options[q.answer]}),
              key: ValueKey('lesson_q${qi}_result'),
              style: TextStyle(
                color: picked == q.answer ? Colors.green[700] : Colors.red[700],
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
