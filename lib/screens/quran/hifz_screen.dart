import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/recite_matcher.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../settings_screen.dart' show pickOption;
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// يقسّم الآية لكلمات. علامات الوقف والرموز الصغيرة تلتصق بالكلمة اللي قبلها
/// حتى ما تنحسب كلمة لوحدها.
List<String> hifzWords(String verse) {
  final out = <String>[];
  var lead = ''; // رمز ببداية الآية (مثل ۞) يلتصق بالكلمة اللي بعده
  for (final t in verse.split(RegExp(r'\s+'))) {
    if (t.isEmpty) continue;
    final letters = t.replaceAll(RegExp(r'[^\u0621-\u064A\u0671-\u06D3]'), '');
    if (letters.isEmpty) {
      if (out.isNotEmpty) {
        out[out.length - 1] = '${out.last} $t';
      } else {
        lead = '$lead$t ';
      }
    } else {
      out.add('$lead$t');
      lead = '';
    }
  }
  return out;
}

/// التسميع: تختار سورة ومقطع، الآية تنخفي، وتقرأها من حفظك.
/// طريقتين:
/// - بالصوت: الصفحة فارغة، الموبايل يسمعك، وكل كلمة تقرأها صح تنكتب.
///   الكلمة الغلط ما تنكتب أبداً، والتطبيق يطلب تعيدها.
/// - بنفسك: تكشفها كلمة كلمة أو كلها، وتأشر نفسك.
class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key, this.surah = 1});
  final int surah;
  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  late int _surah = widget.surah.clamp(1, 114);
  int _from = 1;
  late int _to = _defaultTo(_surah);
  bool _playAfter = true;

  // أثناء التسميع
  List<int> _queue = [];
  int _idx = -1; // -1 = شاشة الاختيار، _queue.length = النتيجة
  int _shown = 0;
  final Map<int, bool> _results = {};

  // ---------- التسميع بالصوت ----------
  bool _voice = false;
  final SpeechToText _stt = SpeechToText();
  bool _sttReady = false;
  String? _localeId;
  bool _listening = false;
  bool _wantListen = false;
  int _idleSessions = 0;
  bool _heardThisSession = false;

  /// كل كلمات المقطع ورا بعض، ومنو آية كل كلمة
  List<String> _all = const [];
  List<int> _ayahOf = const [];

  /// كم كلمة انكتبت (طابقت) من البداية
  int _pos = 0;
  int _sessionStart = 0;
  int _basmala = 0;
  int _sessionBasmala = 0;

  /// الآيات اللي بيها غلط أو مساعدة (تنعاد بالنهاية)
  final Map<int, int> _mistakes = {};

  /// رسالة تحت الصفحة (مفتاح نص)
  String? _msg;
  bool _msgWarn = false;

  static int _defaultTo(int surah) =>
      QuranService.surah(surah).ayahCount.clamp(1, 10);

  int get _count => QuranService.surah(_surah).ayahCount;

  @override
  void dispose() {
    _wantListen = false;
    if (_sttReady) unawaited(_stt.cancel());
    PlayerService.stop();
    super.dispose();
  }

  List<String> _words(int ayah) =>
      hifzWords(QuranService.display(_surah, ayah, stripBasmala: true));

  void _start(List<int> ayahs, {bool voice = false}) {
    setState(() {
      _queue = ayahs;
      _idx = 0;
      _shown = 0;
      _results.clear();
      _voice = voice;
      _mistakes.clear();
      _pos = 0;
      _sessionStart = 0;
      _basmala = 0;
      _sessionBasmala = 0;
      _msg = null;
      _all = [for (final a in ayahs) ..._words(a)];
      _ayahOf = [
        for (final a in ayahs)
          for (final _ in _words(a)) a,
      ];
    });
    if (voice) _startVoice();
  }

  // ---------------- التسميع بالصوت ----------------

  /// البسملة تنكتب إذا بدا من أول السورة (غير الفاتحة والتوبة)
  bool get _allowBasmala =>
      _queue.isNotEmpty && _queue.first == 1 && _surah != 1 && _surah != 9;

  int get _currentAyah => _pos < _ayahOf.length ? _ayahOf[_pos] : _queue.last;

  void _say(String key, {bool warn = false}) {
    if (!mounted) return;
    setState(() {
      _msg = key;
      _msgWarn = warn;
    });
  }

  Future<void> _startVoice() async {
    if (!_sttReady) {
      try {
        _sttReady = await _stt.initialize(
          onStatus: _onStatus,
          onError: _onError,
        );
      } catch (_) {
        _sttReady = false;
      }
      if (!_sttReady) {
        // رفض إذن الميكروفون يطلع هنا هم: نقول له شلون يوافق
        var perm = true;
        try {
          perm = await _stt.hasPermission;
        } catch (_) {}
        if (!mounted) return;
        _say(perm ? 'hifz_voice_none' : 'hifz_voice_perm', warn: true);
        return;
      }
      try {
        final locales = await _stt.locales();
        String? pick(bool Function(String) f) {
          for (final l in locales) {
            if (f(l.localeId.toLowerCase())) return l.localeId;
          }
          return null;
        }

        _localeId =
            pick((id) => id == 'ar_sa' || id == 'ar-sa') ??
            pick((id) => id == 'ar_iq' || id == 'ar-iq') ??
            pick((id) => id.startsWith('ar')) ??
            (locales.isEmpty ? 'ar-SA' : null);
      } catch (_) {
        _localeId = 'ar-SA';
      }
      if (_localeId == null) {
        _say('hifz_voice_no_ar', warn: true);
        return;
      }
    }
    await PlayerService.stop();
    _wantListen = true;
    _idleSessions = 0;
    _say('hifz_listening');
    await _listen();
  }

  Future<void> _stopVoice() async {
    _wantListen = false;
    if (_sttReady) await _stt.stop();
    _say('hifz_paused');
  }

  Future<void> _listen() async {
    if (!mounted || !_wantListen || _stt.isListening) return;
    _sessionStart = _pos;
    _sessionBasmala = _basmala;
    _heardThisSession = false;
    // الميكروفون واحد للتطبيق كله: نرجّع السماع لهاي الشاشة
    _stt.statusListener = _onStatus;
    _stt.errorListener = _onError;
    try {
      await _stt.listen(
        onResult: _onResult,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: false,
          localeId: _localeId,
          listenFor: const Duration(minutes: 1),
          pauseFor: const Duration(seconds: 4),
        ),
      );
    } catch (_) {
      _wantListen = false;
      _say('hifz_voice_none', warn: true);
    }
  }

  void _onStatus(String status) {
    if (!mounted) return;
    if (status == SpeechToText.listeningStatus) {
      setState(() => _listening = true);
    } else if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      setState(() => _listening = false);
      if (status != SpeechToText.doneStatus) return;
      // جلسة الاستماع خلصت (سكت شوية). نرجع نسمع وحدنا، بس إذا سكت
      // ٣ مرات ورا بعض نوقف حتى ما يبقى الميكروفون شغال على الفاضي.
      _idleSessions = _heardThisSession ? 0 : _idleSessions + 1;
      if (_idleSessions >= 3) {
        _wantListen = false;
        _say('hifz_paused');
        return;
      }
      if (_wantListen && _pos < _all.length) {
        Future.delayed(const Duration(milliseconds: 300), _listen);
      }
    }
  }

  void _onError(SpeechRecognitionError e) {
    if (!mounted) return;
    final m = e.errorMsg;
    if (m.contains('permission')) {
      _wantListen = false;
      _say('hifz_voice_perm', warn: true);
    } else if (m.contains('network') || m.contains('server')) {
      _wantListen = false;
      _say('hifz_voice_net', warn: true);
    } else if (m.contains('language')) {
      _wantListen = false;
      _say('hifz_voice_no_ar', warn: true);
    }
    // غير هاي (ما سمع شي أو سكت) الجلسة تخلص وترجع وحدها
  }

  void _onResult(SpeechRecognitionResult r) {
    if (!mounted || _pos >= _all.length) return;
    if (r.recognizedWords.trim().isNotEmpty) _heardThisSession = true;
    final step = matchRecitation(
      _all,
      r.recognizedWords,
      start: _sessionStart,
      basmalaDone: _sessionBasmala,
      allowBasmala: _allowBasmala,
    );
    var changed = false;
    if (step.basmala > _basmala) {
      _basmala = step.basmala;
      changed = true;
    }
    if (step.matched > _pos) {
      final before = _currentAyah;
      _pos = step.matched;
      changed = true;
      _msg = 'hifz_listening';
      _msgWarn = false;
      if (_currentAyah != before || _pos >= _all.length) {
        HapticFeedback.lightImpact();
      }
    }
    // الكلمة الغلط ما تنكتب. نطلب الإعادة بس لما الجملة تخلص (مو بالنص)
    // لأن الموبايل يصحح الكلام وهو يسمع.
    if (r.finalResult && step.wrong > 0) {
      _mistakes[_currentAyah] = (_mistakes[_currentAyah] ?? 0) + 1;
      _msg = 'hifz_repeat';
      _msgWarn = true;
      changed = true;
      HapticFeedback.mediumImpact();
    }
    if (r.finalResult) _sessionStart = _pos;
    if (changed) setState(() {});
    if (_pos >= _all.length) _finishVoice();
  }

  void _finishVoice() {
    _wantListen = false;
    if (_sttReady) unawaited(_stt.stop());
    setState(() {
      for (final a in _queue) {
        _results[a] = (_mistakes[a] ?? 0) == 0;
      }
      _idx = _queue.length;
    });
  }

  /// مساعدة: يكتب الكلمة الجاية (وتنحسب الآية للمراجعة)
  Future<void> _voiceHelp() async {
    if (_pos >= _all.length) return;
    final restart = _wantListen;
    _wantListen = false;
    if (_sttReady && _stt.isListening) await _stt.cancel();
    setState(() {
      _mistakes[_currentAyah] = (_mistakes[_currentAyah] ?? 0) + 1;
      _pos++;
      _sessionStart = _pos;
      _msg = null;
    });
    if (_pos >= _all.length) {
      _finishVoice();
      return;
    }
    if (restart) {
      _wantListen = true;
      Future.delayed(const Duration(milliseconds: 300), _listen);
    }
  }

  Future<void> _play(int ayah) async {
    final s = AppScope.read(context);
    try {
      await PlayerService.playAyahs(
        ayahReciterById(s.ayahReciter),
        _surah,
        ayah,
        ayah,
        saveData: s.ayahSaveData,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('net_error'))));
    }
  }

  void _reveal(int n) {
    final total = _words(_queue[_idx]).length;
    final was = _shown;
    setState(() => _shown = (_shown + n).clamp(0, total));
    if (_playAfter && was < total && _shown >= total) _play(_queue[_idx]);
  }

  void _mark(bool ok) {
    setState(() {
      _results[_queue[_idx]] = ok;
      _idx++;
      _shown = 0;
    });
    PlayerService.stop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('hifz_title'))),
      body: SafeArea(
        child: _idx < 0
            ? _setup(context)
            : _idx >= _queue.length
            ? _summary(context)
            : _voice
            ? _voiceTest(context)
            : _test(context),
      ),
    );
  }

  Widget _setup(BuildContext context) {
    final ayahs = [for (var i = 1; i <= _count; i++) i];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.tr('hifz_intro'),
          style: TextStyle(fontSize: 16, color: AppColors.textSoft),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            key: const Key('hifz_surah'),
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(context.tr('hifz_surah')),
            subtitle: Text(
              context.surahName(_surah, QuranService.surah(_surah).name),
            ),
            trailing: const Icon(Icons.expand_more),
            onTap: () async {
              final i = await pickOption(context, context.tr('hifz_surah'), [
                for (var n = 1; n <= 114; n++)
                  '${context.num(n)}. ${context.surahName(n, QuranService.surah(n).name)}',
              ], _surah - 1);
              if (i == null) return;
              setState(() {
                _surah = i + 1;
                _from = 1;
                _to = _defaultTo(_surah);
              });
            },
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(context.tr('hifz_from'))),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      key: const Key('hifz_from'),
                      value: _from,
                      items: [
                        for (final a in ayahs)
                          DropdownMenuItem(
                            value: a,
                            child: Text(context.num(a)),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        _from = v!;
                        if (_to < _from) _to = _from;
                      }),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(context.tr('hifz_to'))),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      key: const Key('hifz_to'),
                      value: _to,
                      items: [
                        for (final a in ayahs.where((a) => a >= _from))
                          DropdownMenuItem(
                            value: a,
                            child: Text(context.num(a)),
                          ),
                      ],
                      onChanged: (v) => setState(() => _to = v!),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Card(
          child: SwitchListTile(
            key: const Key('hifz_play_after'),
            title: Text(context.tr('hifz_play_after')),
            subtitle: Text(context.tr('hifz_play_after_hint')),
            value: _playAfter,
            onChanged: (v) => setState(() => _playAfter = v),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('hifz_voice_start'),
          icon: const Icon(Icons.mic),
          label: Text(context.tr('hifz_voice_start')),
          onPressed: () =>
              _start([for (var a = _from; a <= _to; a++) a], voice: true),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr('hifz_voice_hint'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.textSoft),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          key: const Key('hifz_start'),
          icon: const Icon(Icons.visibility_outlined),
          label: Text(context.tr('hifz_self_start')),
          onPressed: () => _start([for (var a = _from; a <= _to; a++) a]),
        ),
      ],
    );
  }

  Widget _test(BuildContext context) {
    final ayah = _queue[_idx];
    final words = _words(ayah);
    final done = _shown >= words.length;
    final style = TextStyle(
      fontFamily: AppTheme.quranFont,
      fontFamilyFallback: AppTheme.quranFallback,
      fontSize: 26,
      height: 1.9,
      color: AppColors.text,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.tr('hifz_progress', {
            'i': context.num(_idx + 1),
            'n': context.num(_queue.length),
          }),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.textSoft),
        ),
        const SizedBox(height: 4),
        Text(
          '${context.surahName(_surah, QuranService.surah(_surah).name)} • ${context.num(ayah)}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < words.length; i++)
                    i < _shown
                        ? Text(AppTheme.qt(words[i]), style: style)
                        : Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              AppTheme.qt(words[i]),
                              style: style.copyWith(color: Colors.transparent),
                            ),
                          ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (!done) ...[
          Text(
            context.tr('hifz_recite_now'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.textSoft),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('hifz_word'),
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(context.tr('hifz_next_word')),
                  onPressed: () => _reveal(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('hifz_all'),
                  icon: const Icon(Icons.done_all),
                  label: Text(context.tr('hifz_show_ayah')),
                  onPressed: () => _reveal(words.length),
                ),
              ),
            ],
          ),
        ] else ...[
          Text(
            context.tr('hifz_how_did_you_do'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('hifz_ok'),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(context.tr('hifz_ok')),
                  onPressed: () => _mark(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('hifz_wrong'),
                  icon: const Icon(Icons.refresh),
                  label: Text(context.tr('hifz_wrong')),
                  onPressed: () => _mark(false),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        TextButton.icon(
          key: const Key('hifz_listen'),
          icon: const Icon(Icons.volume_up_outlined),
          label: Text(context.tr('hifz_listen')),
          onPressed: () => _play(ayah),
        ),
      ],
    );
  }

  /// صفحة التسميع بالصوت: ورقة فارغة، تنكتب بيها بس الكلمات اللي طابقت
  Widget _voiceTest(BuildContext context) {
    final style = TextStyle(
      fontFamily: AppTheme.quranFont,
      fontFamilyFallback: AppTheme.quranFallback,
      fontSize: 26,
      height: 1.9,
      color: AppColors.text,
    );
    final ayahNo = _queue.indexOf(_currentAyah) + 1;
    // الكلمات اللي انكتبت، ورقم الآية بعد كل آية كملت
    final written = <Widget>[];
    for (var i = 0; i < _pos; i++) {
      written.add(Text(AppTheme.qt(_all[i]), style: style));
      final last = i + 1 >= _ayahOf.length || _ayahOf[i + 1] != _ayahOf[i];
      if (last) {
        written.add(
          Text(
            '﴿${context.num(_ayahOf[i])}﴾',
            style: style.copyWith(color: AppColors.primary),
          ),
        );
      }
    }
    final warn = _msgWarn;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.tr('hifz_progress', {
            'i': context.num(ayahNo),
            'n': context.num(_queue.length),
          }),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.textSoft),
        ),
        const SizedBox(height: 4),
        Text(
          context.surahName(_surah, QuranService.surah(_surah).name),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Container(
            key: const Key('hifz_page'),
            constraints: const BoxConstraints(minHeight: 220),
            padding: const EdgeInsets.all(16),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_allowBasmala && _basmala >= kBasmala.length)
                    Text(
                      QuranService.displayBasmala,
                      textAlign: TextAlign.center,
                      style: style,
                    ),
                  Wrap(spacing: 6, runSpacing: 6, children: written),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_msg != null)
          Text(
            context.tr(_msg!),
            key: const Key('hifz_msg'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: warn ? FontWeight.w700 : FontWeight.w500,
              color: warn ? AppColors.danger : AppColors.textSoft,
            ),
          ),
        const SizedBox(height: 14),
        Center(
          child: SizedBox(
            width: 84,
            height: 84,
            child: FloatingActionButton.large(
              key: const Key('hifz_mic'),
              heroTag: null,
              tooltip: context.tr(
                _listening || _wantListen ? 'hifz_mic_stop' : 'hifz_mic_start',
              ),
              backgroundColor: _listening
                  ? AppColors.accent
                  : AppColors.primary,
              onPressed: () =>
                  _wantListen || _listening ? _stopVoice() : _startVoice(),
              child: Icon(
                _listening ? Icons.mic : Icons.mic_none,
                size: 40,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(
            _listening || _wantListen ? 'hifz_mic_stop' : 'hifz_mic_start',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.textSoft),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('hifz_voice_help'),
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(context.tr('hifz_next_word')),
                onPressed: _voiceHelp,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('hifz_listen'),
                icon: const Icon(Icons.volume_up_outlined),
                label: Text(context.tr('hifz_listen')),
                onPressed: () async {
                  await _stopVoice();
                  await _play(_currentAyah);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _summary(BuildContext context) {
    final wrong = [
      for (final a in _queue)
        if (_results[a] == false) a,
    ];
    final ok = _queue.length - wrong.length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(
          wrong.isEmpty ? Icons.emoji_events_outlined : Icons.task_alt,
          size: 56,
          color: AppColors.accent,
        ),
        const SizedBox(height: 10),
        Text(
          context.tr('hifz_result', {
            'ok': context.num(ok),
            'n': context.num(_queue.length),
          }),
          key: const Key('hifz_result'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (wrong.isNotEmpty)
          Text(
            context.tr('hifz_review_list', {
              'list': wrong.map(context.num).join('، '),
            }),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
        const SizedBox(height: 18),
        if (wrong.isNotEmpty)
          FilledButton.icon(
            key: const Key('hifz_redo_wrong'),
            icon: const Icon(Icons.replay),
            label: Text(context.tr('hifz_redo_wrong')),
            onPressed: () => _start(wrong, voice: _voice),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('hifz_again'),
          icon: const Icon(Icons.tune),
          label: Text(context.tr('hifz_new')),
          onPressed: () => setState(() => _idx = -1),
        ),
      ],
    );
  }
}
