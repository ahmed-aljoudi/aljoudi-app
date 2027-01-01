import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/recite_voice.dart';
import '../../services/settings_service.dart';
import '../../services/tarteel_model.dart';
import '../../services/voice_search.dart';
import '../../theme/app_theme.dart';
import '../quran/quran_reader_screen.dart';
import 'tarteel_widgets.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// البحث عن آية بالصوت: تقرا جزء منها ويطلعلك وين هي.
/// بنموذج ترتيل بدون نت إذا نازل ومختار، وإلا بخدمة الموبايل.
/// إذا [returnPage] صحيح ترجع الشاشة رقم الصفحة بدل ما تفتح المصحف.
class VoiceSearchScreen extends StatefulWidget {
  const VoiceSearchScreen({super.key, this.returnPage = true});
  final bool returnPage;

  /// للفحص بس: مصدر صوت بديل
  @visibleForTesting
  static ReciteVoice Function(String path)? debugVoice;

  @override
  State<VoiceSearchScreen> createState() => _VoiceSearchScreenState();
}

class _VoiceSearchScreenState extends State<VoiceSearchScreen> {
  ReciteVoice? _voice;
  SpeechToText? _stt;
  bool _listening = false;
  String _final = '';
  String _tail = '';
  String? _error;
  List<AyahHit> _hits = const [];

  String get _heard => '$_final $_tail'.trim();

  @override
  void dispose() {
    unawaited(_voice?.dispose());
    unawaited(_stt?.cancel());
    super.dispose();
  }

  void _onText(String text, bool isFinal) {
    if (!mounted) return;
    setState(() {
      if (isFinal) {
        _final = '$_final $text'.trim();
        _tail = '';
      } else {
        _tail = text;
      }
      _hits = VoiceSearch.find(_heard);
    });
  }

  Future<void> _start() async {
    await PlayerService.stop().catchError((_) {});
    setState(() {
      _error = null;
      _final = '';
      _tail = '';
      _hits = const [];
    });
    if (!mounted) return;
    final s = AppScope.read(context);
    if (s.reciteEngine == 'tarteel') {
      final path = await TarteelModels.pathIfReady(
        TarteelModels.byId(s.tarteelModel),
      );
      if (path != null) {
        _voice ??= (VoiceSearchScreen.debugVoice ?? TarteelVoice.new)(path);
        final err = await _voice!.start(_onText);
        if (!mounted) return;
        if (err == null) {
          setState(() => _listening = true);
          return;
        }
        if (err != 'tarteel_failed') {
          setState(() => _error = err);
          return;
        }
      }
    }
    _stt ??= SpeechToText();
    var ready = false;
    try {
      ready = await _stt!.initialize();
    } catch (_) {}
    if (!mounted) return;
    if (!ready) {
      setState(() => _error = 'hifz_voice_none');
      return;
    }
    String? locale;
    try {
      final all = await _stt!.locales();
      for (final l in all) {
        if (l.localeId.toLowerCase().startsWith('ar')) {
          locale = l.localeId;
          break;
        }
      }
    } catch (_) {}
    setState(() => _listening = true);
    await _stt!.listen(
      onResult: (SpeechRecognitionResult r) {
        if (!mounted) return;
        setState(() {
          _final = r.recognizedWords;
          _tail = '';
          _hits = VoiceSearch.find(_heard);
          if (r.finalResult) _listening = false;
        });
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
        localeId: locale ?? 'ar-SA',
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _stop() async {
    await _voice?.stop();
    await _stt?.stop();
    if (mounted) setState(() => _listening = false);
  }

  void _open(AyahHit h) {
    final page = QuranService.pageOf(h.surah, h.ayah);
    AppScope.read(context).setLastAyah(h.surah, h.ayah);
    if (widget.returnPage) {
      Navigator.of(context).pop(page);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => QuranReaderScreen(initialPage: page)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('tarteel_voice_search'))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            context.tr('tarteel_search_hint'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, color: AppColors.textSoft),
          ),
          const SizedBox(height: 20),
          Center(
            child: Material(
              color: _listening ? TarteelColors.red : TarteelColors.button,
              borderRadius: BorderRadius.circular(24),
              elevation: _listening ? 8 : 2,
              child: InkWell(
                key: const Key('voice_search_mic'),
                borderRadius: BorderRadius.circular(24),
                onTap: _listening ? _stop : _start,
                child: SizedBox(
                  width: 96,
                  height: 96,
                  child: Icon(
                    _listening ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 52,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Text(
              context.tr(_error!),
              textAlign: TextAlign.center,
              style: const TextStyle(color: TarteelColors.red, fontSize: 16),
            ),
          if (_heard.isNotEmpty)
            Text(
              _heard,
              key: const Key('voice_search_heard'),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontSize: 18),
            ),
          const SizedBox(height: 12),
          if (_heard.isNotEmpty && _hits.isEmpty && !_listening)
            Text(
              context.tr('tarteel_search_none'),
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSoft, fontSize: 16),
            ),
          for (final h in _hits)
            Card(
              child: ListTile(
                key: Key('voice_hit_${h.surah}_${h.ayah}'),
                title: Text(
                  '${context.surahName(h.surah, QuranService.surah(h.surah).name)} • ${context.tr('ayah_n', {'n': context.num(h.ayah)})}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  AppTheme.qt(
                    QuranService.display(h.surah, h.ayah, stripBasmala: true),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppTheme.quranFont,
                    fontFamilyFallback: AppTheme.quranFallback,
                    fontSize: 20,
                    height: 1.8,
                  ),
                ),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => _open(h),
              ),
            ),
        ],
      ),
    );
  }
}
