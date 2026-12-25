import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/audio_downloads.dart';
import '../../services/media_api.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// صفحة القارئ: يختار نوع التلاوة (مرتل، مجود...) ويشغّل أي سورة
class ReciterScreen extends StatefulWidget {
  const ReciterScreen({super.key, required this.reciter, this.prefer});
  final Reciter reciter;

  /// نوع التلاوة اللي تنفتح عليه (مثل المعلّم من قسم أحكام التجويد)
  final RecitationType? prefer;
  @override
  State<ReciterScreen> createState() => _ReciterScreenState();
}

class _ReciterScreenState extends State<ReciterScreen> {
  late Moshaf _moshaf;

  @override
  void initState() {
    super.initState();
    final p = widget.prefer;
    _moshaf = p == null
        ? widget.reciter.defaultMoshaf
        : widget.reciter.moshafs.firstWhere(
            (m) => m.type == p,
            orElse: () => widget.reciter.defaultMoshaf,
          );
  }

  Future<void> _play(int surah) async {
    try {
      await PlayerService.playSurah(widget.reciter, _moshaf, surah);
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  Future<void> _download(int surah) async {
    try {
      await AudioDownloads.download(widget.reciter.id, _moshaf, surah);
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  Future<void> _delete(int surah) async {
    final ok = await confirmDanger(
      context,
      titleKey: 'delete_download_title',
      messageKey: 'delete_download_msg',
    );
    if (ok) await AudioDownloads.delete(widget.reciter.id, _moshaf, surah);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final r = widget.reciter;
    final isMine = s.reciterId == r.id && s.moshafId == _moshaf.id;
    final surahs = _moshaf.surahs.toList()..sort();
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(r.name)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (r.moshafs.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: DropdownButtonFormField<int>(
                initialValue: _moshaf.id,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr('recitation_kind'),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                items: [
                  for (final m in r.moshafs)
                    DropdownMenuItem(
                      value: m.id,
                      child: Text(m.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) => setState(
                  () => _moshaf = r.moshafs.firstWhere((m) => m.id == id),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: Text(
                _moshaf.name,
                style: TextStyle(fontSize: 17, color: AppColors.textSoft),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: surahs.isEmpty
                        ? null
                        : () => _play(surahs.first),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(context.tr('play_all')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isMine
                        ? null
                        : () async {
                            await s.setReciter(r.id, _moshaf.id, r.name);
                            if (context.mounted) {
                              showSnack(
                                context,
                                context.tr('reciter_set_done'),
                              );
                            }
                          },
                    icon: Icon(isMine ? Icons.check : Icons.favorite_border),
                    label: Text(
                      context.tr(isMine ? 'my_reciter' : 'set_my_reciter'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              context.tr('set_my_reciter_hint'),
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
          SectionTitle(
            context.tr('surahs_count', {'n': context.num(surahs.length)}),
            icon: Icons.format_list_numbered,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              context.tr('download_hint'),
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
          ValueListenableBuilder<int>(
            valueListenable: AudioDownloads.changed,
            builder: (context, _, _) => FutureBuilder<Set<int>>(
              future: AudioDownloads.downloaded(r.id, _moshaf),
              builder: (context, snap) {
                final local = snap.data ?? const <int>{};
                return ValueListenableBuilder<Map<String, double>>(
                  valueListenable: AudioDownloads.progress,
                  builder: (context, prog, _) =>
                      ValueListenableBuilder<NowPlaying?>(
                        valueListenable: PlayerService.now,
                        builder: (context, np, _) => Column(
                          children: [
                            for (final n in surahs)
                              _SurahRow(
                                number: n,
                                playing:
                                    np?.reciterId == r.id && np?.surah == n,
                                downloaded: local.contains(n),
                                progress:
                                    prog[AudioDownloads.progressKey(
                                      r.id,
                                      _moshaf,
                                      n,
                                    )],
                                onTap: () => _play(n),
                                onDownload: () => _download(n),
                                onDelete: () => _delete(n),
                              ),
                          ],
                        ),
                      ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.number,
    required this.playing,
    required this.downloaded,
    required this.progress,
    required this.onTap,
    required this.onDownload,
    required this.onDelete,
  });
  final int number;
  final bool playing;
  final bool downloaded;
  final double? progress;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final surah = QuranService.surah(number);
    Widget dl;
    if (progress != null) {
      dl = SizedBox(
        width: 40,
        height: 40,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: CircularProgressIndicator(
            value: progress == 0 ? null : progress,
            strokeWidth: 3,
          ),
        ),
      );
    } else if (downloaded) {
      // نازلة: علامة التنزيل تروح ويطلع مسح (أحمد ٢٥ ك١)
      dl = IconButton(
        key: ValueKey('surah_delete_$number'),
        tooltip: context.tr('delete_download_title'),
        icon: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
        onPressed: onDelete,
      );
    } else {
      dl = IconButton(
        key: ValueKey('surah_download_$number'),
        tooltip: context.tr('download_surah'),
        icon: Icon(Icons.download_rounded, color: AppColors.textSoft),
        onPressed: onDownload,
      );
    }
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      color: playing ? AppColors.accentSoft : null,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 4),
        leading: CircleAvatar(
          backgroundColor: AppColors.primarySoft,
          child: Text(
            context.num(number),
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text(
          context.surahName(number, surah.name),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            dl,
            Icon(
              playing ? Icons.graphic_eq : Icons.play_circle_fill,
              color: AppColors.primaryMid,
              size: 32,
            ),
          ],
        ),
      ),
    );
  }
}
