import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/recite_session.dart';
import '../../services/settings_service.dart';
import '../../services/tarteel_log.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// ألوان قسم الترتيل (نفس معنى المصحف المعلّم: أخضر = هسه، أحمر = غلط)
class TarteelColors {
  TarteelColors._();
  static const Color green = Color(0xFF1E9E63);
  static const Color greenSoft = Color(0xFF9CCB3B);
  static const Color red = Color(0xFFD93A3A);
  static const Color button = Color(0xFF34C28A);
}

/// يقسم الكلمة: (الفراغ اللي قبلها + أول حرف بحركاته، والباقي). للتلميح.
/// يرجّع null إذا الكلمة حرف واحد.
(String, String)? firstLetterSplit(String text) {
  final runes = text.runes.toList();
  var i = 0;
  // الفراغ والرموز اللي قبل أول حرف
  while (i < runes.length && !_isLetter(runes[i])) {
    i++;
  }
  if (i >= runes.length) return null;
  i++; // الحرف
  // حركاته وعلاماته الصغيرة
  while (i < runes.length && !_isLetter(runes[i]) && runes[i] != 0x20) {
    i++;
  }
  if (i >= runes.length) return null;
  return (
    String.fromCharCodes(runes.sublist(0, i)),
    String.fromCharCodes(runes.sublist(i)),
  );
}

bool _isLetter(int c) =>
    (c >= 0x0621 && c <= 0x064A) || (c >= 0x0671 && c <= 0x06D3);

/// حلقة هدف اليوم: كم صفحة من الهدف، والرقم بالنص
class TarteelRing extends StatelessWidget {
  const TarteelRing({
    super.key,
    required this.done,
    required this.goal,
    this.size = 34,
    this.stroke = 3,
    this.label,
  });
  final int done;
  final int goal;
  final double size;
  final double stroke;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final v = goal <= 0 ? 0.0 : (done / goal).clamp(0.0, 1.0);
    return Semantics(
      label: context.tr('tarteel_goal_today', {
        'n': context.num(done),
        'g': context.num(goal),
      }),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: v,
                strokeWidth: stroke,
                backgroundColor: TarteelColors.red.withValues(alpha: 0.18),
                color: v >= 1 ? TarteelColors.green : TarteelColors.red,
              ),
            ),
            Text(
              label ?? context.num(done),
              style: TextStyle(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الكلمة اللي غلط بيها: الصحيحة بخط المصحف، شنو انسمع، وزر يسمّع الآية
Future<void> showTarteelWordSheet(
  BuildContext context, {
  required String word,
  required int surah,
  required int ayah,
  String? heard,
}) => showModalBottomSheet(
  context: context,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  builder: (ctx) {
    final s = AppScope.of(ctx);
    return SafeArea(
      child: Padding(
        key: const Key('tarteel_word_sheet'),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ctx.tr('tarteel_word_title'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.textSoft),
            ),
            const SizedBox(height: 6),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                AppTheme.qt(word),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.quranFont,
                  fontFamilyFallback: AppTheme.quranFallback,
                  fontSize: 40,
                  height: 1.8,
                  color: TarteelColors.green,
                ),
              ),
            ),
            Text(
              '${ctx.surahName(surah, QuranService.surah(surah).name)} • ${ctx.tr('ayah_n', {'n': ctx.num(ayah)})}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            if (heard != null && heard.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                ctx.tr('tarteel_word_heard', {'w': heard}),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: TarteelColors.red),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const Key('tarteel_word_play'),
              icon: const Icon(Icons.volume_up_rounded),
              label: Text(ctx.tr('tarteel_word_play')),
              onPressed: () async {
                try {
                  await PlayerService.playAyahs(
                    ayahReciterById(s.ayahReciter),
                    surah,
                    ayah,
                    ayah,
                    saveData: s.ayahSaveData,
                  );
                } catch (_) {
                  if (ctx.mounted) showSnack(ctx, ctx.tr('net_error'));
                }
              },
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(ctx.tr('tarteel_word_back')),
            ),
          ],
        ),
      ),
    );
  },
);

/// الشريط تحت صفحة الترتيل: عدد الأغلاط، الآيات اللي خلصت، الوقت،
/// وأزرار المساعدة والإخفاء والرجوع، وزر كبير للبدء والوقف.
/// «المزيد» بالترتيل: صار بالشريط الفوگاني (أحمد ٢٤ ك١)، والشريط الجوّه
/// بس أغلاطي • أظهر الآيات • المايك • اكشف كلمة • رجوع آية
class TarteelMoreButton extends StatelessWidget {
  const TarteelMoreButton({
    super.key,
    required this.session,
    required this.hintLetter,
    required this.onHintLetter,
    required this.onEngine,
    this.bookmarked = false,
    this.onBookmark,
    this.onSettings,
  });
  final ReciteSession session;
  final bool hintLetter;
  final VoidCallback onHintLetter;
  final VoidCallback onEngine;
  final bool bookmarked;
  final VoidCallback? onBookmark;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final r = session;
      return PopupMenuButton<String>(
        key: const Key('tarteel_more'),
        tooltip: context.tr('tarteel_more'),
        onSelected: (v) => switch (v) {
          'word' => r.done ? null : r.help(),
          'ayah' => r.done ? null : r.helpAyah(),
          'start' => r.pos == 0 ? null : r.back(toStart: true),
          'letter' => onHintLetter(),
          'engine' => onEngine(),
          'mark' => onBookmark?.call(),
          'settings' => onSettings?.call(),
          _ => null,
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            key: const Key('tarteel_timer'),
            enabled: false,
            child: ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(
                '${context.tr('tarteel_time_tip')}: '
                '${context.num(TarteelBar._clockOf(r.elapsed))}',
              ),
            ),
          ),
          PopupMenuItem(
            key: const Key('tarteel_show_ayah'),
            value: 'ayah',
            enabled: !r.done,
            child: ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: Text(context.tr('tarteel_show_ayah')),
            ),
          ),
          PopupMenuItem(
            key: const Key('tarteel_back_page'),
            value: 'start',
            enabled: r.pos > 0,
            child: ListTile(
              leading: const Icon(Icons.keyboard_double_arrow_left_rounded),
              title: Text(context.tr('tarteel_back_page')),
            ),
          ),
          CheckedPopupMenuItem(
            key: const Key('tarteel_hint'),
            value: 'letter',
            checked: hintLetter,
            child: Text(context.tr('tarteel_hint_letter')),
          ),
          if (onBookmark != null)
            PopupMenuItem(
              key: const Key('tarteel_mark'),
              value: 'mark',
              child: ListTile(
                leading: Icon(
                  bookmarked ? Icons.bookmark : Icons.bookmark_border,
                ),
                title: Text(
                  context.tr(bookmarked ? 'bookmark_remove' : 'bookmark_add'),
                ),
              ),
            ),
          if (onSettings != null)
            PopupMenuItem(
              key: const Key('tarteel_settings'),
              value: 'settings',
              child: ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: Text(context.tr('view_settings')),
              ),
            ),
          PopupMenuItem(
            key: const Key('tarteel_engine'),
            value: 'engine',
            child: ListTile(
              leading: Icon(
                r.offline ? Icons.offline_bolt_rounded : Icons.cloud_outlined,
              ),
              title: Text(
                context.tr(
                  r.offline ? 'recite_engine_offline' : 'recite_engine_google',
                ),
              ),
            ),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.more_vert_rounded, size: 24),
              Text(
                context.tr('tarteel_more'),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class TarteelBar extends StatefulWidget {
  const TarteelBar({
    super.key,
    required this.session,
    required this.pageColor,
    required this.textColor,
    required this.hidden,
    required this.hintLetter,
    required this.onHide,
    required this.onHintLetter,
    required this.onMode,
    required this.onPeek,
    required this.onAgain,
    required this.onEngine,
    required this.onNext,
    this.onMistakes,
    this.onHearMe,
    this.hearMePlaying = false,
    this.bookmarked = false,
    this.onBookmark,
    this.onSettings,
  });
  final ReciteSession session;
  final Color pageColor;
  final Color textColor;

  /// الصفحة مخفية (امتحان) أو ظاهرة (متابعة التلاوة)
  final bool hidden;
  final bool hintLetter;
  final VoidCallback onHide;
  final VoidCallback onHintLetter;

  /// كبسة مطوّلة على الزر الأخضر: يبدّل لوضع الاستماع
  final VoidCallback onMode;
  final ValueChanged<bool> onPeek;
  final VoidCallback onAgain;
  final VoidCallback onEngine;
  final VoidCallback? onNext;

  /// زر «أغلاطي»: يفتح صفحة الأغلاط
  final VoidCallback? onMistakes;

  /// «اسمع تلاوتك»: يشغّل صوتك المحفوظ (يبين بس إذا انحفظ)
  final VoidCallback? onHearMe;
  final bool hearMePlaying;

  /// حفظ الصفحة والإعدادات: صارت بـ«المزيد» هنا بس (ما تتكرر فوگ)
  final bool bookmarked;
  final VoidCallback? onBookmark;
  final VoidCallback? onSettings;

  static String _clockOf(Duration d) => _TarteelBarState._clock(d);

  @override
  State<TarteelBar> createState() => _TarteelBarState();
}

class _TarteelBarState extends State<TarteelBar> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.session.listening) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// (الآيات اللي خلصت، كل آيات الصفحة)
  (int, int) _ayat(ReciteSession r) {
    if (r.total == 0) return (0, 0);
    final all = <(int, int)>{};
    final done = <(int, int)>{};
    (int, int)? prev;
    for (var k = 0; k < r.total; k++) {
      final ref = r.refAt(k);
      all.add(ref);
      if (prev != null && prev != ref && k <= r.pos) done.add(prev);
      prev = ref;
    }
    if (r.done && prev != null) done.add(prev);
    return (done.length, all.length);
  }

  static String _clock(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final r = widget.session;
      final (done, all) = _ayat(r);
      final warn = r.msgWarn && r.msg != null ? context.tr(r.msg!) : null;
      final big = Material(
        color: TarteelColors.button,
        borderRadius: BorderRadius.circular(18),
        elevation: r.listening ? 6 : 1,
        shadowColor: TarteelColors.button,
        child: InkWell(
          key: const Key('tarteel_main'),
          borderRadius: BorderRadius.circular(18),
          onLongPress: widget.onMode,
          onTap: r.done
              ? widget.onAgain
              : r.listening
              ? r.pause
              : r.start,
          child: SizedBox(
            width: 64,
            height: 64,
            // بدون Tooltip حتى الكبسة المطوّلة تبدّل الوضع (Tooltip ياكلها)
            child: Semantics(
              button: true,
              label: context.tr(
                r.done
                    ? 'recite_again'
                    : r.listening
                    ? 'hifz_mic_stop'
                    : 'hifz_mic_start',
              ),
              child: Icon(
                r.done
                    ? Icons.replay_rounded
                    : r.listening
                    ? Icons.stop_rounded
                    : Icons.mic_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
          ),
        ),
      );
      // شريط واحد مرتّب، كل الأزرار بصف واحد وكل زر بيه اسمه (طلب أحمد ٢٤ ك١):
      // أغلاطي • إخفاء الآيات • المايك بالنص • اكشف كلمة • رجوع آية (المزيد فوگ)
      Widget tool(
        IconData icon,
        String label,
        VoidCallback? onTap, {
        Key? key,
        bool on = false,
        Color? color,
        VoidCallback? onLongStart,
        VoidCallback? onLongEnd,
        int flex = 2,
        int? badge,
        int hints = 0,
      }) => Expanded(
        flex: flex,
        child: GestureDetector(
          onLongPressStart: onLongStart == null ? null : (_) => onLongStart(),
          onLongPressEnd: onLongEnd == null ? null : (_) => onLongEnd(),
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              decoration: on
                  ? BoxDecoration(
                      color: TarteelColors.green.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    )
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (badge != null)
                    // «أغلاطي»: العدد نفسه بداخل دائرة بدل علامة التعجب (أحمد ٢٤ ك١).
                    // هادئة بالصفر، وحمرة من يصير غلط
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: badge > 0
                            ? TarteelColors.red
                            : TarteelColors.green.withValues(alpha: 0.12),
                        border: Border.all(
                          color: badge > 0
                              ? TarteelColors.red
                              : TarteelColors.green.withValues(alpha: 0.7),
                          width: 2,
                        ),
                      ),
                      // بلا أغلاط: صح خضرة (أحمد: حلوه الفكرة)
                      child: badge == 0
                          ? const Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: TarteelColors.green,
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: Text(
                                  context.num(badge),
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.1,
                                    fontWeight: FontWeight.w800,
                                    color: badge > 0
                                        ? Colors.white
                                        : TarteelColors.green,
                                  ),
                                ),
                              ),
                            ),
                    )
                  else
                    Badge(
                      // «اكشف كلمة»: كم مرة كشف (مساعدات، مو أغلاط)
                      isLabelVisible: hints > 0,
                      label: Text(context.num(hints)),
                      textStyle: TextStyle(
                        fontFamily: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.fontFamily,
                        fontSize: 12,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                      backgroundColor: const Color(0xFFB7791F),
                      textColor: Colors.white,
                      offset: const Offset(10, -6),
                      child: Icon(
                        icon,
                        size: 26,
                        color: onTap == null
                            ? widget.textColor.withValues(alpha: 0.3)
                            : color ?? widget.textColor.withValues(alpha: 0.85),
                      ),
                    ),
                  const SizedBox(height: 2),
                  // كل الأسماء بنفس الحجم وبسطر واحد
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: widget.textColor.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      // المايك بالنص، وتحته كم آية خلصت (بدال الحبّات الملوّنة)
      final mic = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            big,
            const SizedBox(height: 3),
            Text(
              r.startedAt == null && !r.listening && !r.done
                  ? context.tr('tarteel_tap_start')
                  : context.tr('tarteel_ayat_of', {
                      'n': context.num(done),
                      't': context.num(all),
                    }),
              key: const Key('tarteel_progress'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: TarteelColors.green,
              ),
            ),
          ],
        ),
      );
      final row = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          tool(
            Icons.error_outline_rounded,
            context.tr('tarteel_my_mistakes'),
            widget.onMistakes,
            key: const Key('tarteel_mistakes_btn'),
            color: r.mistakes > 0 ? TarteelColors.red : null,
            badge: r.mistakes,
          ),
          tool(
            widget.hidden
                ? Icons.visibility_rounded
                : Icons.visibility_off_rounded,
            context.tr(widget.hidden ? 'tbar_show' : 'tbar_hide'),
            widget.onHide,
            key: const Key('tarteel_eye'),
            on: !widget.hidden,
            onLongStart: widget.hidden ? () => widget.onPeek(true) : null,
            onLongEnd: widget.hidden ? () => widget.onPeek(false) : null,
          ),
          mic,
          // «اكشف الكلمة الجاية» طلع من «المزيد» للشريط (أحمد ٢٤ ك١)
          tool(
            Icons.lightbulb_rounded,
            context.tr('tarteel_word_btn'),
            r.done ? null : r.help,
            key: const Key('tarteel_help'),
            color: const Color(0xFFE8B21E),
            hints: r.helps,
          ),
          tool(
            Icons.replay_rounded,
            context.tr('tarteel_back_ayah'),
            r.pos == 0 ? null : () => r.back(),
            key: const Key('tarteel_back'),
          ),
        ],
      );
      return Material(
        key: const Key('tarteel_bar'),
        color: widget.pageColor,
        elevation: 8,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            6,
            8,
            6,
            8 + MediaQuery.of(context).padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (warn != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    warn,
                    key: const Key('tarteel_warn'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: TarteelColors.red,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              // سطر الشرح فوك الأزرار انشال (أحمد ٢٤ ك١): الصفحة أكبر
              if (r.done)
                _DonePanel(
                  mistakes: r.mistakes,
                  time: _clock(r.elapsed),
                  onAgain: widget.onAgain,
                  onNext: widget.onNext,
                  onHearMe: widget.onHearMe,
                  hearMePlaying: widget.hearMePlaying,
                  textColor: widget.textColor,
                ),
              row,
            ],
          ),
        ),
      );
    },
  );
}

class _DonePanel extends StatelessWidget {
  const _DonePanel({
    required this.mistakes,
    required this.time,
    required this.onAgain,
    required this.onNext,
    required this.textColor,
    this.onHearMe,
    this.hearMePlaying = false,
  });
  final int mistakes;
  final String time;
  final VoidCallback onAgain;
  final VoidCallback? onNext;
  final Color textColor;
  final VoidCallback? onHearMe;
  final bool hearMePlaying;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('tarteel_done'),
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      children: [
        Text(
          context.tr(
            mistakes == 0 ? 'tarteel_done_perfect' : 'tarteel_done_page',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: mistakes == 0 ? TarteelColors.green : textColor,
          ),
        ),
        Text(
          context.tr('tarteel_done_stats', {
            'm': context.num(mistakes),
            't': context.num(time),
          }),
          textAlign: TextAlign.center,
          style: TextStyle(color: textColor.withValues(alpha: 0.75)),
        ),
        if (onHearMe != null)
          TextButton.icon(
            key: const Key('tarteel_hear_me'),
            icon: Icon(
              hearMePlaying ? Icons.stop_rounded : Icons.headphones_rounded,
            ),
            label: Text(
              context.tr(hearMePlaying ? 'player_stop' : 'tarteel_hear_me'),
            ),
            onPressed: onHearMe,
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('tarteel_again'),
                icon: const Icon(Icons.replay_rounded),
                label: Text(context.tr('recite_again')),
                onPressed: onAgain,
              ),
            ),
            if (onNext != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('tarteel_next'),
                  style: FilledButton.styleFrom(
                    backgroundColor: TarteelColors.green,
                  ),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(context.tr('recite_next')),
                  onPressed: onNext,
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

/// الشريط تحت صفحة الترتيل بوضع «استمع»: زر كبير يشغّل تلاوة المقرئ،
/// وسهم يفتح «حدد الآيات». كبسة مطوّلة على الزر ترجع للتسميع.
class TarteelListenBar extends StatelessWidget {
  const TarteelListenBar({
    super.key,
    required this.pageColor,
    required this.textColor,
    required this.onPlay,
    required this.onSettings,
    required this.onMode,
  });
  final Color pageColor;
  final Color textColor;
  final VoidCallback onPlay;
  final VoidCallback onSettings;
  final VoidCallback onMode;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: PlayerService.now,
    builder: (context, now, _) {
      final playing = now != null;
      return Material(
        key: const Key('tarteel_listen_bar'),
        color: pageColor,
        elevation: 8,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            10,
            8,
            10,
            8 + MediaQuery.of(context).padding.bottom,
          ),
          child: Row(
            children: [
              Material(
                color: TarteelColors.button,
                borderRadius: BorderRadius.circular(18),
                elevation: playing ? 6 : 1,
                shadowColor: TarteelColors.button,
                child: InkWell(
                  key: const Key('tarteel_listen_main'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: playing
                      ? () => PlayerService.stop().catchError((_) {})
                      : onPlay,
                  onLongPress: onMode,
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: Semantics(
                      button: true,
                      label: context.tr(
                        playing ? 'tarteel_listen_stop' : 'tarteel_listen_play',
                      ),
                      child: Icon(
                        playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('tarteel_reciter_recital'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    Text(
                      playing ? now.title : context.tr('tarteel_listen_hint'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: textColor.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.outlined(
                key: const Key('tarteel_listen_settings'),
                tooltip: context.tr('tarteel_pick_ayat'),
                icon: Icon(Icons.keyboard_arrow_up_rounded, color: textColor),
                onPressed: onSettings,
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// الأوسمة: اللي وصلها ملوّنة، والباقي باهتة حتى يعرف شنو جاي
class TarteelBadges extends StatelessWidget {
  const TarteelBadges({super.key, required this.log, this.onlyEarned = false});
  final TarteelLog log;
  final bool onlyEarned;

  static const Map<String, IconData> icons = {
    'first': Icons.flag_rounded,
    'perfect': Icons.workspace_premium_rounded,
    'streak3': Icons.local_fire_department_rounded,
    'streak7': Icons.local_fire_department_rounded,
    'streak30': Icons.whatshot_rounded,
    'pages10': Icons.menu_book_rounded,
    'pages100': Icons.auto_stories_rounded,
    'juz': Icons.military_tech_rounded,
    'hours10': Icons.timer_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final list = [
      for (final b in log.badges)
        if (!onlyEarned || b.$2) b,
    ];
    return Wrap(
      key: const Key('tarteel_badges'),
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (id, earned) in list)
          Tooltip(
            message: context.tr('tarteel_badge_${id}_tip'),
            child: Container(
              key: Key('badge_$id'),
              width: 96,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                color: earned
                    ? TarteelColors.green.withValues(alpha: 0.12)
                    : AppColors.textSoft.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: earned
                      ? TarteelColors.green.withValues(alpha: 0.5)
                      : AppColors.textSoft.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    icons[id] ?? Icons.star_rounded,
                    size: 28,
                    color: earned
                        ? const Color(0xFFE0A21B)
                        : AppColors.textSoft.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr('tarteel_badge_$id'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: earned
                          ? AppColors.text
                          : AppColors.textSoft.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
