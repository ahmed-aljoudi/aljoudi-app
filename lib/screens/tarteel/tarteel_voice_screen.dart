// «تلاواتي المحفوظة»: آخر ١٠ تلاوات بصوتك (على الموبايل بس)، تسمعها
// أو تمسحها.
import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/settings_service.dart';
import '../../services/voice_tape.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'tarteel_widgets.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

class TarteelVoiceScreen extends StatefulWidget {
  const TarteelVoiceScreen({super.key});

  @override
  State<TarteelVoiceScreen> createState() => _TarteelVoiceScreenState();
}

class _TarteelVoiceScreenState extends State<TarteelVoiceScreen> {
  final AudioPlayer _player = AudioPlayer();
  List<File>? _files;
  String? _playing;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((st) {
      if (st.processingState == ProcessingState.completed && mounted) {
        setState(() => _playing = null);
      }
    });
    _load();
  }

  Future<void> _load() async {
    final f = await VoiceTape.list();
    if (mounted) setState(() => _files = f);
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _toggle(File f) async {
    if (_playing == f.path) {
      await _player.stop();
      setState(() => _playing = null);
      return;
    }
    final vol = AppScope.read(context).quranVolume;
    await PlayerService.stop();
    try {
      await _player.setFilePath(f.path);
      await _player.setVolume(vol);
      setState(() => _playing = f.path);
      unawaited(_player.play());
    } catch (_) {
      if (mounted) showSnack(context, context.tr('tarteel_voice_missing'));
    }
  }

  Future<void> _deleteAll() async {
    final ok = await confirmDanger(
      context,
      titleKey: 'tarteel_voice_delete_all',
      messageKey: 'tarteel_voice_delete_msg',
    );
    if (!ok) return;
    await _player.stop();
    await VoiceTape.deleteAll();
    _playing = null;
    await _load();
  }

  String _len(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final files = _files;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr('tarteel_my_voice')),
        actions: [
          if (files != null && files.isNotEmpty)
            IconButton(
              key: const Key('voice_delete_all'),
              tooltip: context.tr('tarteel_voice_delete_all'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _deleteAll,
            ),
        ],
      ),
      body: files == null
          ? const Center(child: CircularProgressIndicator())
          : files.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.headphones_rounded,
                      size: 56,
                      color: AppColors.accent,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('tarteel_voice_none'),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
                  child: Text(
                    context.tr('tarteel_voice_note'),
                    style: TextStyle(color: AppColors.textSoft),
                  ),
                ),
                for (final f in files)
                  Builder(
                    builder: (context) {
                      final (at, page, len) = VoiceTape.info(f);
                      final on = _playing == f.path;
                      return ListTile(
                        key: Key('voice_${at.millisecondsSinceEpoch}'),
                        leading: CircleAvatar(
                          backgroundColor: TarteelColors.green.withValues(
                            alpha: 0.14,
                          ),
                          child: Icon(
                            on ? Icons.stop_rounded : Icons.play_arrow_rounded,
                            color: TarteelColors.green,
                          ),
                        ),
                        title: Text(
                          context.tr('tarteel_page_short', {
                            'p': context.num(page),
                          }),
                        ),
                        subtitle: Text(
                          '${MaterialLocalizations.of(context).formatMediumDate(at)}'
                          ' · ${context.num(_len(len))}',
                        ),
                        onTap: () => _toggle(f),
                      );
                    },
                  ),
              ],
            ),
    );
  }
}
