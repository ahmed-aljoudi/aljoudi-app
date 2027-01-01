import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/tajweed_check/tajweed_checker.dart';
import '../../services/tarteel_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'tarteel_widgets.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// «اختبر تلاوتي» (كان «صحّح تجويدي»): يختار آية، يقرأها، ويشوف على كل كلمة ملاحظة المعلّم:
/// أحمر للغلط الواضح (حرف، حركة، كلمة ساقطة)، برتقالي لملاحظة تجويد
/// (مد، غنة، قلقلة، إخفاء...). كله على الموبايل بعد تنزيل الملفات مرة وحدة.
class TajweedCheckScreen extends StatefulWidget {
  const TajweedCheckScreen({super.key, this.surah = 1, this.ayah = 1});
  final int surah;
  final int ayah;

  /// للفحص: بدل المايك (يرجّع الصوت مباشرة)
  @visibleForTesting
  static Future<Float32List?> Function()? debugRecord;

  @override
  State<TajweedCheckScreen> createState() => _TajweedCheckScreenState();
}

enum _Phase { idle, recording, working }

class _TajweedCheckScreenState extends State<TajweedCheckScreen> {
  late int _surah = widget.surah;
  late int _ayah = widget.ayah;
  bool? _ready;
  String? _error;
  _Phase _phase = _Phase.idle;
  TajweedResult? _result;
  AudioRecorder? _rec;
  StreamSubscription<Uint8List>? _sub;
  final _bytes = BytesBuilder(copy: false);
  Timer? _limit;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final r = await TajweedFiles.ready();
    if (mounted) setState(() => _ready = r);
  }

  @override
  void dispose() {
    _limit?.cancel();
    _sub?.cancel();
    _rec?.dispose();
    super.dispose();
  }

  List<String> get _words => [
    for (final t in QuranService.display(_surah, _ayah).split(' '))
      if (RegExp('[\u0621-\u064A\u0671]').hasMatch(t)) t,
  ];

  int get _ayahCount => QuranService.surah(_surah).ayahCount;

  void _go(int surah, int ayah) => setState(() {
    _surah = surah;
    _ayah = ayah;
    _result = null;
    _error = null;
  });

  Future<void> _download() async {
    setState(() => _error = null);
    final r = await TajweedFiles.download();
    if (!mounted) return;
    setState(
      () => _error = r == null || r == 'cancel' ? null : 'tarteel_err_$r',
    );
    await _check();
  }

  Future<void> _delete() async {
    final ok = await confirmDanger(
      context,
      titleKey: 'tajweed_delete',
      messageKey: 'tajweed_delete_confirm',
    );
    if (!ok) return;
    await TajweedFiles.delete();
    if (mounted) setState(() => _result = null);
    await _check();
  }

  Future<void> _start() async {
    setState(() {
      _error = null;
      _result = null;
    });
    final d = TajweedCheckScreen.debugRecord;
    if (d != null) {
      final a = await d();
      if (a != null) await _analyse(a);
      return;
    }
    _rec ??= AudioRecorder();
    try {
      if (!await _rec!.hasPermission()) {
        setState(() => _error = 'hifz_voice_perm');
        return;
      }
      _bytes.clear();
      final s = await _rec!.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      _sub = s.listen(_bytes.add);
      // أطول آية تنقرأ بأقل من ٥ دقايق
      _limit = Timer(const Duration(minutes: 5), _stop);
      setState(() => _phase = _Phase.recording);
    } catch (e) {
      debugPrint('tajweed rec: $e');
      setState(() => _error = 'tajweed_failed');
    }
  }

  Future<void> _stop() async {
    _limit?.cancel();
    try {
      await _rec?.stop();
    } catch (_) {}
    await _sub?.cancel();
    _sub = null;
    final b = _bytes.takeBytes();
    final pcm = Int16List.sublistView(b, 0, b.length ~/ 2 * 2);
    final a = Float32List(pcm.length);
    for (var i = 0; i < pcm.length; i++) {
      a[i] = pcm[i] / 32768;
    }
    await _analyse(a);
  }

  Future<void> _analyse(Float32List audio) async {
    setState(() => _phase = _Phase.working);
    try {
      final r = await TajweedChecker.check(audio, _surah, _ayah);
      if (!mounted) return;
      setState(() {
        _result = r;
        _phase = _Phase.idle;
      });
    } catch (e) {
      debugPrint('tajweed check: $e');
      if (mounted) {
        setState(() {
          _error = 'tajweed_failed';
          _phase = _Phase.idle;
        });
      }
    }
  }

  String get _noteLang {
    final l = context.lang;
    return isArabicBase(l) ? 'ar' : (l == 'fr' ? 'fr' : 'en');
  }

  void _showNotes(int k, String word, CheckedWord w) {
    final lang = _noteLang;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          key: const Key('tajweed_notes_sheet'),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                word,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.quranFont,
                  fontFamilyFallback: AppTheme.quranFallback,
                  fontSize: 30,
                ),
              ),
              const SizedBox(height: 8),
              for (final n in w.notes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    n.severity == 'jali'
                        ? Icons.error_outline_rounded
                        : Icons.music_note_rounded,
                    color: n.severity == 'jali' ? TarteelColors.red : _orange,
                  ),
                  title: Text(n.msg[lang] ?? n.msg['en'] ?? ''),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static const _orange = Color(0xFFE08A2E);

  Future<void> _pickSurah() async {
    final n = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: ListView.builder(
          itemCount: 114,
          itemBuilder: (ctx, i) {
            final s = QuranService.surah(i + 1);
            return ListTile(
              key: Key('tajweed_surah_${i + 1}'),
              title: Text(ctx.surahName(i + 1, s.name)),
              subtitle: Text(ctx.tr('ayat_count', {'n': ctx.num(s.ayahCount)})),
              onTap: () => Navigator.of(ctx).pop(i + 1),
            );
          },
        ),
      ),
    );
    if (n != null) _go(n, 1);
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    final r = _result;
    final s = QuranService.surah(_surah);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('tajweed_check'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            context.tr('tajweed_check_hint'),
            style: TextStyle(
              color: AppColors.textSoft,
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          if (_ready == false) _downloadCard(),
          if (_ready == true) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('tajweed_pick_surah'),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text(
                      context.surahName(_surah, s.name),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: _phase == _Phase.idle ? _pickSurah : null,
                  ),
                ),
                IconButton(
                  key: const Key('tajweed_prev'),
                  tooltip: context.tr('a11y_prev_ayah'),
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: _phase == _Phase.idle && _ayah > 1
                      ? () => _go(_surah, _ayah - 1)
                      : null,
                ),
                Text(
                  context.tr('tajweed_ayah_n', {'n': context.num(_ayah)}),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                IconButton(
                  key: const Key('tajweed_next'),
                  tooltip: context.tr('a11y_next_ayah'),
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: _phase == _Phase.idle && _ayah < _ayahCount
                      ? () => _go(_surah, _ayah + 1)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Wrap(
                    key: const Key('tajweed_words'),
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var k = 0; k < words.length; k++)
                        _word(k, words[k], r),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(child: _recordButton()),
            const SizedBox(height: 12),
            if (_phase == _Phase.working)
              Text(context.tr('tajweed_working'), textAlign: TextAlign.center),
            if (_phase == _Phase.recording)
              Text(
                context.tr('tajweed_listening'),
                textAlign: TextAlign.center,
              ),
            if (r != null && _phase == _Phase.idle)
              ..._summary(r, words.length),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              context.tr(_error!),
              key: const Key('tajweed_error'),
              textAlign: TextAlign.center,
              style: TextStyle(color: TarteelColors.red),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            context.tr('tajweed_teacher_note'),
            key: const Key('tajweed_teacher_note'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSoft,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (_ready == true)
            Center(
              child: TextButton.icon(
                key: const Key('tajweed_delete'),
                icon: const Icon(Icons.delete_outline),
                label: Text(context.tr('tajweed_delete')),
                onPressed: _phase == _Phase.idle ? _delete : null,
              ),
            ),
        ],
      ),
    );
  }

  Widget _word(int k, String word, TajweedResult? r) {
    final w = r != null && k < r.words.length ? r.words[k] : null;
    final color = w == null || r!.silent
        ? null
        : w.ok
        ? TarteelColors.green
        : w.jali
        ? TarteelColors.red
        : _orange;
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color?.withValues(alpha: w!.ok ? 0.08 : 0.16),
        borderRadius: BorderRadius.circular(8),
        border: color != null && !w!.ok
            ? Border.all(color: color, width: 1.5)
            : null,
      ),
      child: Text(
        word,
        style: TextStyle(
          fontFamily: AppTheme.quranFont,
          fontFamilyFallback: AppTheme.quranFallback,
          fontSize: 26,
          height: 1.7,
          color: color != null && !w!.ok ? color : null,
        ),
      ),
    );
    if (w == null || w.ok) {
      return KeyedSubtree(key: Key('tajweed_w_$k'), child: child);
    }
    return InkWell(
      key: Key('tajweed_w_$k'),
      borderRadius: BorderRadius.circular(8),
      onTap: () => _showNotes(k, word, w),
      child: child,
    );
  }

  Widget _recordButton() {
    final rec = _phase == _Phase.recording;
    final busy = _phase == _Phase.working;
    return SizedBox(
      width: 96,
      height: 96,
      child: busy
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            )
          : FilledButton(
              key: const Key('tajweed_record'),
              style: FilledButton.styleFrom(
                shape: const CircleBorder(),
                backgroundColor: rec ? TarteelColors.red : AppColors.primary,
                padding: EdgeInsets.zero,
              ),
              onPressed: rec ? _stop : _start,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(rec ? Icons.stop_rounded : Icons.mic_rounded, size: 36),
                  Text(
                    context.tr(rec ? 'tajweed_rec_stop' : 'tajweed_rec_start'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
    );
  }

  List<Widget> _summary(TajweedResult r, int total) {
    if (r.silent) {
      return [
        Text(
          context.tr('tajweed_silent'),
          key: const Key('tajweed_silent'),
          textAlign: TextAlign.center,
        ),
      ];
    }
    final ok = r.words.where((w) => w.ok).length;
    return [
      Text(
        context.tr('tajweed_result', {
          'n': context.num(ok),
          't': context.num(total),
        }),
        key: const Key('tajweed_result'),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        children: [
          _legend(TarteelColors.red, 'tajweed_clear'),
          _legend(_orange, 'tajweed_fine'),
        ],
      ),
      if (ok < total) ...[
        const SizedBox(height: 6),
        Text(
          context.tr('tajweed_tap_word'),
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSoft),
        ),
      ],
    ];
  }

  Widget _legend(Color c, String key) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 6),
      Text(context.tr(key)),
    ],
  );

  Widget _downloadCard() {
    final mb = context.num(TajweedFiles.megabytes.round());
    return Card(
      key: const Key('tajweed_download_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: ValueListenableBuilder<Map<String, double>>(
          valueListenable: TarteelModels.progress,
          builder: (context, prog, _) {
            final p = prog[TajweedFiles.model.id] ?? prog[TajweedFiles.data.id];
            if (p != null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(value: p),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('tarteel_downloading', {
                            'p': context.num((p * 100).round()),
                          }),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          for (final f in TajweedFiles.all) {
                            TarteelModels.cancel(f);
                          }
                        },
                        child: Text(context.tr('tarteel_cancel')),
                      ),
                    ],
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('tajweed_download_hint')),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('tajweed_download'),
                  icon: const Icon(Icons.download),
                  label: Text(context.tr('tarteel_download', {'mb': mb})),
                  onPressed: _download,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
