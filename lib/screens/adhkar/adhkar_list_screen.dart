import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../data/daily_duas.dart';
import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../data/hisn_translations.dart';
import '../../data/opendua_data.dart';
import '../../services/azkar_audio.dart';
import '../../services/dhikr_voice.dart';
import 'afasy_card.dart';
import '../../services/feel_service.dart';
import '../../services/player_service.dart';
import '../../data/ayah_reciters.dart';
import '../../services/settings_service.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
import '../quran/ayah_card_screen.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// قائمة أذكار قسم واحد، كل ذكر بيه عداد.
/// اضغط على البطاقة حتى تعدّ، والعداد ينحفظ لحد نهاية اليوم.
class AdhkarListScreen extends StatefulWidget {
  const AdhkarListScreen({super.key, required this.category});
  final AdhkarCategory category;
  @override
  State<AdhkarListScreen> createState() => _AdhkarListScreenState();
}

class _AdhkarListScreenState extends State<AdhkarListScreen> {
  late Map<int, int> _progress;
  final _keys = <int, GlobalKey>{};
  GlobalKey _keyOf(int i) => _keys.putIfAbsent(i, GlobalKey.new);

  /// خلص الذكر رقم i: ننزل للذكر اللي بعده اللي بعده ما خلص
  void _goNext(int i, int total, int Function(int) countOf) {
    int? next;
    for (var k = i + 1; k < total; k++) {
      if ((_progress[k] ?? 0) < countOf(k)) {
        next = k;
        break;
      }
    }
    if (next == null) return;
    final n = next;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final ctx = _keys[n]?.currentContext;
      if (ctx != null) {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.04,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
        return;
      }
      // الذكر اللي بعده بعده ما انبنى (الذكر الحالي طويل): ننزل لآخر الذكر الحالي
      final cur = _keys[i]?.currentContext;
      if (cur == null) return;
      final box = cur.findRenderObject() as RenderBox?;
      final scroll = Scrollable.maybeOf(cur);
      final viewBox = scroll?.context.findRenderObject() as RenderBox?;
      if (box == null || scroll == null || viewBox == null) return;
      final bottom = box
          .localToGlobal(Offset(0, box.size.height), ancestor: viewBox)
          .dy;
      final pos = scroll.position;
      final to = (pos.pixels + bottom).clamp(
        pos.minScrollExtent,
        pos.maxScrollExtent,
      );
      await pos.animateTo(
        to,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
      final again = _keys[n]?.currentContext;
      if (again != null && again.mounted) {
        await Scrollable.ensureVisible(again, alignment: 0.04);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _progress = AppScope.read(context).adhkarProgress(widget.category.id);
  }

  String _textOf(Dhikr d) {
    if (d.quran != null) {
      return QuranService.versesText(
        d.quran!.surah,
        d.quran!.from,
        d.quran!.to,
      );
    }
    return d.text ?? '';
  }

  void _tap(int i, Dhikr d) {
    final done = _progress[i] ?? 0;
    if (done >= d.count) return;
    final s = AppScope.read(context);
    if (done + 1 == d.count) {
      FeelService.pulse(s.tasbeehHaptic);
    } else {
      FeelService.tick(s.tasbeehHaptic);
    }
    if (s.beadSound != 'off') {
      FeelService.click(s.beadSound, s.soundsVolume);
    }
    setState(() => _progress[i] = done + 1);
    AppScope.read(context).saveAdhkarProgress(widget.category.id, _progress);
    final all = [...widget.category.items, ...widget.category.more];
    if (done + 1 == d.count && s.adhkarAutoNext) {
      _goNext(i, all.length, (k) => all[k].count);
    }
    // علامة الإنجاز: لما يكمل كل أذكار القسم الأساسية نهنّيه مرة وحدة
    final items = widget.category.items;
    if (done + 1 == d.count &&
        i < items.length &&
        [
          for (var k = 0; k < items.length; k++)
            (_progress[k] ?? 0) >= items[k].count,
        ].every((x) => x)) {
      showSnack(
        context,
        context.tr('adhkar_all_done', {
          'name': widget.category.titleFor(context.isAr),
        }),
      );
    }
  }

  Future<void> _resetAll() async {
    final ok = await confirmAction(
      context,
      title: context.tr('adhkar_reset_title'),
      message: context.tr('adhkar_reset_message', {
        'name': widget.category.titleFor(context.isAr),
      }),
      confirmLabel: context.tr('adhkar_reset_confirm'),
    );
    if (!ok) return;
    setState(() => _progress = {});
    if (mounted) {
      await AppScope.read(
        context,
      ).saveAdhkarProgress(widget.category.id, _progress);
    }
    if (mounted) showSnack(context, context.tr('adhkar_reset_done'));
  }

  @override
  void dispose() {
    DhikrVoice.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.category.items;
    final more = widget.category.more;
    final finished = [
      for (var i = 0; i < items.length; i++)
        if ((_progress[i] ?? 0) >= items[i].count) i,
    ].length;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(widget.category.titleFor(context.isAr)),
        actions: [
          IconButton(
            tooltip: context.tr('adhkar_reset_title'),
            icon: const Icon(Icons.restart_alt),
            onPressed: _resetAll,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(34),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            // سطر واحد: باللغات الطويلة يصغر بدل ما ينكسر لسطرين
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                context.tr('adhkar_progress', {
                  'done': context.num(finished),
                  'total': context.num(items.length),
                }),
                maxLines: 1,
                style: TextStyle(color: AppColors.onColorSoft, fontSize: 17),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (AppScope.of(context).azkarVoice == 'afasy' &&
              (widget.category.id == 'morning' ||
                  widget.category.id == 'evening'))
            AfasyCard(evening: widget.category.id == 'evening'),
          Expanded(child: _list(items, more)),
        ],
      ),
    );
  }

  Widget _list(List<Dhikr> items, List<Dhikr> more) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: items.length + (more.isEmpty ? 0 : more.length + 1),
      itemBuilder: (context, row) {
        // بعد الأذكار الأساسية: عنوان "المزيد" وتحته الأذكار الإضافية
        if (more.isNotEmpty && row == items.length) {
          return _MoreHeader(count: more.length);
        }
        final i = row < items.length ? row : row - 1;
        final d = i < items.length ? items[i] : more[i - items.length];
        final count = _progress[i] ?? 0;
        final done = count >= d.count;
        final text = _textOf(d);
        final isQuran = d.quran != null;
        return Card(
          key: Key('dhikr_card_$i'),
          color: done ? AppColors.primarySoft : AppColors.surface,
          child: InkWell(
            key: _keyOf(i),
            borderRadius: BorderRadius.circular(18),
            onTap: () => _tap(i, d),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (done)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        key: Key('dhikr_done_$i'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.accent,
                            size: 22,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            context.tr('adhkar_item_done'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (d.title != null)
                    Text(
                      d.titleFor(context.isAr)!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                  if (d.instruction != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        d.instruction!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textSoft,
                        ),
                      ),
                    ),
                  if (d.prefix != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        AppTheme.qt(d.prefix!),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.quranFont,
                          fontFamilyFallback: AppTheme.quranFallback,
                          fontSize: 20,
                          color: AppColors.primaryMid,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    isQuran ? AppTheme.qt(text) : text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: isQuran
                          ? AppTheme.quranFont
                          : AppTheme.duaFont,
                      fontFamilyFallback: isQuran
                          ? AppTheme.quranFallback
                          : null,
                      fontSize: isQuran ? 24 : 25,
                      height: isQuran ? 2.0 : 1.9,
                      color: AppColors.text,
                    ),
                  ),
                  // معنى الذكر بلغة الواجهة من «حصن المسلم» (IslamHouse.com، بإذنهم
                  // ٣١ ك١، أحمد: «اي ضيفها»)، ويا المصدر ورابط صفحة الكتاب
                  if (!context.isAr && !isQuran)
                    if (hisnMeaningFor(context.lang, d.text, openDuaKey)
                        case final meaning?) ...[
                      const SizedBox(height: 6),
                      Text(
                        meaning,
                        key: const ValueKey('dhikr_meaning_hisn'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: AppColors.text),
                      ),
                      InkWell(
                        key: const ValueKey('hisn_source'),
                        onTap: () =>
                            ShareService.openUrl(hisnPageUrl(context.lang)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            '${context.tr('dl_adhan_source')}: IslamHouse.com',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSoft,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ]
                    // وإذا ماكو ترجمة بلغته: المعنى بالإنكليزي (OpenDua، CC BY 4.0)
                    else if (openDuaFor(d.text) case final clip?) ...[
                      const SizedBox(height: 6),
                      Text(
                        clip.meaningEn,
                        key: const ValueKey('dhikr_meaning'),
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 16, color: AppColors.text),
                      ),
                      Text(
                        '${context.tr('azkar_meaning')}: OpenDua (CC BY 4.0)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSoft,
                        ),
                      ),
                    ],
                  if (d.virtue != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      context.tr('adhkar_virtue', {'text': d.virtue}),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.primaryMid,
                      ),
                    ),
                  ],
                  // سطر الدرجة (من رواه ورقمه وحكمه) بدل سطر المصدر إذا موجود
                  if ((d.grade ?? d.source) != null)
                    Text(
                      d.grade ?? d.source!,
                      key: const ValueKey('dhikr_grade'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                    ),
                  const Divider(height: 18),
                  Row(
                    children: [
                      Builder(
                        builder: (btnCtx) => IconButton(
                          tooltip: context.tr('adhkar_share'),
                          icon: Icon(Icons.share, color: AppColors.primary),
                          onPressed: () => ShareService.shareText(
                            btnCtx,
                            '${d.prefix != null && d.instruction == null ? '${d.prefix}\n' : ''}$text',
                            reference: d.quran != null
                                ? d.quran!.label(context)
                                : d.source,
                          ),
                        ),
                      ),
                      // أحمد ٣١ ك١: «شارك كصورة» ويا المصدر دائمًا
                      if ((d.quran != null
                              ? d.quran!.label(context)
                              : (d.grade ?? d.source))
                          case final ref?)
                        IconButton(
                          key: const ValueKey('dhikr_image'),
                          tooltip: context.tr('share_as_image'),
                          icon: Icon(
                            Icons.image_rounded,
                            color: AppColors.primary,
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AyahCardScreen(
                                text: text,
                                reference: ref,
                                quran: d.quran != null,
                              ),
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: context.tr('adhkar_copy'),
                        icon: Icon(Icons.copy, color: AppColors.primary),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: text));
                          if (context.mounted) {
                            showSnack(context, context.tr('adhkar_copied'));
                          }
                        },
                      ),
                      if (AppScope.of(context).adhkarAudioOn)
                        _ListenButton(dhikr: d, text: text),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _Counter(
                              count: count,
                              total: d.count,
                              done: done,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MoreHeader extends StatelessWidget {
  const _MoreHeader({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
      child: Row(
        children: [
          Icon(Icons.add_circle_outline, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('adhkar_more', {'n': context.num(count)}),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.count,
    required this.total,
    required this.done,
  });
  final int count;
  final int total;
  final bool done;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: done ? AppColors.primary : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done) Icon(Icons.check_circle, color: AppColors.accent, size: 22),
          if (done) const SizedBox(width: 6),
          Text(
            done
                ? context.tr('adhkar_done', {'n': context.num(total)})
                : context.tr('adhkar_counter', {
                    'count': context.num(count),
                    'total': context.num(total),
                  }),
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: done ? AppColors.white : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// زر الصوت: الآيات بصوت القارئ المختار، وباقي الأذكار بصوت قارئ الموبايل
class _ListenButton extends StatelessWidget {
  const _ListenButton({required this.dhikr, required this.text});
  final Dhikr dhikr;
  final String text;

  Future<void> _play(BuildContext context) async {
    final q = dhikr.quran;
    if (q != null) {
      final s = AppScope.read(context);
      try {
        await PlayerService.playAyahs(
          ayahReciterById(s.ayahReciter),
          q.surah,
          q.from,
          q.to,
          saveData: s.ayahSaveData,
        );
      } catch (_) {
        if (context.mounted) showSnack(context, context.tr('net_error'));
      }
      return;
    }
    if (DhikrVoice.playing.value == text) {
      await DhikrVoice.stop();
      return;
    }
    final s = AppScope.read(context);
    // صوت محمد جمعة (OpenDua) إذا مختاره وللذكر تسجيل بنفس نصّه:
    // المحفوظ يشتغل بلا نت، وغير المحفوظ يشتغل من النت وينحفظ وياه
    if (s.azkarVoice == 'jumah') {
      final clip = AzkarAudio.jumahFor(dhikr.text);
      if (clip != null) {
        final isAr = isArabicBase(s.language);
        final saved = await AzkarAudio.saved('jumah', clip.url);
        final played = await DhikrVoice.playRecording(
          saved?.path ?? clip.url,
          text,
          title: dhikr.titleFor(isAr) ?? 'محمد جمعة',
        );
        if (saved == null) unawaited(AzkarAudio.download('jumah', clip.url));
        if (played) return;
      }
    }
    // تسجيل حقيقي إذا موجود ومختار، وإلا صوت الموبايل
    final rec = dhikr.audioAsset;
    if (rec != null && s.dhikrRecordings) {
      final isAr = isArabicBase(s.language);
      final played = await DhikrVoice.playRecording(
        rec,
        text,
        title: dhikr.titleFor(isAr) ?? '',
      );
      if (played) return;
    }
    final ok = await DhikrVoice.speak(
      text,
      voice: s.dhikrTtsVoice,
      pitch: s.dhikrTtsPitch,
    );
    if (!ok && context.mounted) {
      showSnack(context, context.tr('dhikr_tts_missing'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: DhikrVoice.playing,
      builder: (context, now, _) {
        final on = dhikr.quran == null && now == text;
        return IconButton(
          key: const ValueKey('dhikr_listen'),
          tooltip: context.tr(on ? 'dhikr_stop' : 'dhikr_play'),
          icon: Icon(
            on ? Icons.stop_circle_outlined : Icons.volume_up_rounded,
            color: AppColors.primary,
          ),
          onPressed: () => _play(context),
        );
      },
    );
  }
}
