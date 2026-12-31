import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../l10n/strings.dart';
import '../../services/media_api.dart';
import '../../services/player_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// البث المباشر: قنوات فيديو (القرآن الكريم والسنة النبوية من الحرمين)
/// وإذاعات صوتية للقرآن الكريم
class LiveScreen extends StatelessWidget {
  const LiveScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: const PlayerBar(),
    appBar: JAppBar(title: Text(context.tr('live_title'))),
    body: ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: const [LivePanel()],
    ),
  );
}

/// قنوات البث المباشر و/أو الإذاعات، كقطعة داخل أي قائمة.
/// [part]: 'tv' البث بس، 'radio' الإذاعات بس، null الاثنين
class LivePanel extends StatefulWidget {
  const LivePanel({super.key, this.part});
  final String? part;
  @override
  State<LivePanel> createState() => _LivePanelState();
}

class _LivePanelState extends State<LivePanel> {
  late Future<(List<LiveStation>, List<LiveStation>)> _future;
  String _query = '';

  /// الإذاعات العامة تطلع أول (أرقامها من mp3quran)
  static const _topRadios = [109082, 108, 109];

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(List<LiveStation>, List<LiveStation>)> _load({
    bool refresh = false,
  }) async {
    final tv = await MediaApi.liveTv(
      refresh: refresh,
    ).catchError((_) => <LiveStation>[]);
    final radios = await MediaApi.radios(refresh: refresh);
    final sorted = [
      for (final id in _topRadios) ...radios.where((r) => r.id == id),
      ...radios.where((r) => !_topRadios.contains(r.id)),
    ];
    return (tv, sorted);
  }

  Future<void> _playRadio(LiveStation st) async {
    try {
      await PlayerService.playLive(st);
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final part = widget.part;
    return FutureBuilder<(List<LiveStation>, List<LiveStation>)>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError || snap.data == null) {
          return NetErrorView(
            onRetry: () => setState(() {
              _future = _load(refresh: true);
            }),
          );
        }
        final (tv, radios) = snap.data!;
        final shown = MediaApi.searchStations(radios, _query);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (part == 'tv' && tv.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(context.tr('no_results'))),
              ),
            if (part != 'radio' && tv.isNotEmpty) ...[
              SectionTitle(context.tr('live_tv'), icon: Icons.live_tv),
              for (final ch in tv)
                Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.pinkSoft,
                      child: Icon(Icons.live_tv, color: AppColors.primary),
                    ),
                    title: Text(
                      ch.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(context.tr('live_tv_hint')),
                    trailing: const GoChevron(),
                    onTap: () {
                      PlayerService.stop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LiveVideoScreen(station: ch),
                        ),
                      );
                    },
                  ),
                ),
            ],
            if (part != 'tv') ...[
              SectionTitle(
                context.tr('live_radios', {'n': context.num(radios.length)}),
                icon: Icons.radio,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: context.tr('search_radio'),
                    // أصغر تلفون (320): التلميح الطويل ينزل لسطر ثاني بدل ما ينقص
                    hintMaxLines: 2,
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(child: Text(context.tr('no_results'))),
                ),
              ValueListenableBuilder<NowPlaying?>(
                valueListenable: PlayerService.now,
                builder: (context, np, _) => Column(
                  children: [
                    for (final r in shown)
                      Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 3,
                        ),
                        color: np?.isLive == true && np?.title == r.name
                            ? AppColors.accentSoft
                            : null,
                        child: ListTile(
                          leading: Icon(
                            Icons.radio,
                            color: AppColors.primaryMid,
                          ),
                          title: Text(r.name),
                          trailing: Icon(
                            np?.isLive == true && np?.title == r.name
                                ? Icons.graphic_eq
                                : Icons.play_circle_fill,
                            color: AppColors.primaryMid,
                            size: 30,
                          ),
                          onTap: () => _playRadio(r),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SourceNote(textKey: 'source_mp3quran'),
          ],
        );
      },
    );
  }
}

/// شاشة بث فيديو مباشر
class LiveVideoScreen extends StatefulWidget {
  const LiveVideoScreen({super.key, required this.station});
  final LiveStation station;
  @override
  State<LiveVideoScreen> createState() => _LiveVideoScreenState();
}

class _LiveVideoScreenState extends State<LiveVideoScreen> {
  late final VideoPlayerController _c;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _c = VideoPlayerController.networkUrl(Uri.parse(widget.station.url));
    _start();
  }

  Future<void> _start() async {
    try {
      await _c.initialize();
      await _c.play();
      if (mounted) setState(() => _error = false);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // اسم صاحب البث تحت الفيديو (أحمد ٢٦ ك١ البند ٦: «موافق»)
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Text(
                context.tr('live_credit', {'name': widget.station.name}),
                key: const ValueKey('live_credit'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ),
            const PlayerBar(),
          ],
        ),
      ),
      backgroundColor: Colors.black,
      appBar: JAppBar(title: Text(widget.station.name)),
      body: Center(
        child: _error
            ? NetErrorView(
                onRetry: () {
                  setState(() => _error = false);
                  _start();
                },
              )
            : ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: _c,
                builder: (context, v, _) {
                  if (!v.isInitialized) {
                    return CircularProgressIndicator(color: AppColors.accent);
                  }
                  return Semantics(
                    button: true,
                    label: context.tr(
                      v.isPlaying ? 'player_pause' : 'player_play',
                    ),
                    child: GestureDetector(
                      onTap: () => v.isPlaying ? _c.pause() : _c.play(),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AspectRatio(
                            aspectRatio: v.aspectRatio,
                            child: VideoPlayer(_c),
                          ),
                          if (!v.isPlaying)
                            const Icon(
                              Icons.play_circle_fill,
                              size: 72,
                              color: Colors.white70,
                            ),
                          if (v.isBuffering)
                            CircularProgressIndicator(color: AppColors.accent),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
