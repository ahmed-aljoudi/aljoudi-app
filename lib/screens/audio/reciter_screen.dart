import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/media_api.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// صفحة القارئ: يختار نوع التلاوة (مرتل، مجود...) ويشغّل أي سورة
class ReciterScreen extends StatefulWidget {
  const ReciterScreen({super.key, required this.reciter});
  final Reciter reciter;
  @override
  State<ReciterScreen> createState() => _ReciterScreenState();
}

class _ReciterScreenState extends State<ReciterScreen> {
  late Moshaf _moshaf;

  @override
  void initState() {
    super.initState();
    _moshaf = widget.reciter.defaultMoshaf;
  }

  Future<void> _play(int surah) async {
    try {
      await PlayerService.playSurah(widget.reciter, _moshaf, surah);
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final r = widget.reciter;
    final isMine = s.reciterId == r.id && s.moshafId == _moshaf.id;
    final surahs = _moshaf.surahs.toList()..sort();
    return Scaffold(
      appBar: AppBar(title: Text(r.name)),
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
                  fillColor: AppColors.white,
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
                style: const TextStyle(fontSize: 17, color: AppColors.textSoft),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: surahs.isEmpty ? null : () => _play(surahs.first),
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
                              showSnack(context, context.tr('reciter_set_done'));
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
              style: const TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
          SectionTitle(
            context.tr('surahs_count', {'n': context.num(surahs.length)}),
            icon: Icons.format_list_numbered,
          ),
          ValueListenableBuilder<NowPlaying?>(
            valueListenable: PlayerService.now,
            builder: (context, np, _) => Column(
              children: [
                for (final n in surahs)
                  _SurahRow(
                    number: n,
                    playing: np?.reciterId == r.id && np?.surah == n,
                    onTap: () => _play(n),
                  ),
              ],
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
    required this.onTap,
  });
  final int number;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surah = QuranService.surah(number);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      color: playing ? AppColors.accentSoft : null,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.primarySoft,
          child: Text(
            context.num(number),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text(
          context.surahName(number, surah.name),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        trailing: Icon(
          playing ? Icons.graphic_eq : Icons.play_circle_fill,
          color: AppColors.primaryMid,
          size: 32,
        ),
      ),
    );
  }
}
