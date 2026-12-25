import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/ayah_audio_store.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'tarteel_play_sheet.dart';
import 'tarteel_widgets.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// إدارة التسجيلات: تنزّل صوت القارئ آية بآية (سورة، جزء، أو المصحف كله)
/// حتى التلاوة والتكرار يشتغلون بلا نت، وتشوف حجم كل قارئ وتمسحه.
class TarteelRecordingsScreen extends StatelessWidget {
  const TarteelRecordingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: const PlayerBar(),
    appBar: JAppBar(title: Text(context.tr('tarteel_recordings'))),
    body: ValueListenableBuilder<int>(
      valueListenable: AyahAudioStore.changed,
      builder: (context, _, _) => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const AyahDownloadProgress(),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
            child: Text(
              context.tr('tarteel_recordings_note'),
              style: TextStyle(color: AppColors.textSoft),
            ),
          ),
          for (final r in kAyahReciters) AyahReciterCard(reciter: r),
        ],
      ),
    ),
  );
}

class AyahDownloadProgress extends StatelessWidget {
  const AyahDownloadProgress({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AyahDownload?>(
    valueListenable: AyahAudioStore.current,
    builder: (context, job, _) {
      if (job == null) return const SizedBox.shrink();
      final r = ayahReciterById(job.reciterId);
      final s = AppScope.of(context);
      return Card(
        key: const Key('recordings_current'),
        color: TarteelColors.green.withValues(alpha: 0.10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('tarteel_rec_downloading', {
                  'r': r.name(s.language),
                  'w': job.label,
                }),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: job.total == 0 ? null : job.done / job.total,
                color: TarteelColors.green,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('tarteel_rec_progress', {
                        'n': context.num(job.done),
                        't': context.num(job.total),
                      }),
                    ),
                  ),
                  TextButton(
                    key: const Key('recordings_cancel'),
                    onPressed: AyahAudioStore.cancel,
                    child: Text(context.tr('tarteel_rec_stop')),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class AyahReciterCard extends StatelessWidget {
  const AyahReciterCard({super.key, required this.reciter});
  final AyahReciter reciter;

  Future<void> _get(
    BuildContext context,
    List<(int, int)> ayahs,
    String label,
  ) async {
    final s = AppScope.read(context);
    if (AyahAudioStore.current.value != null) {
      showSnack(context, context.tr('tarteel_rec_busy'));
      return;
    }
    final failed = await AyahAudioStore.download(
      reciter,
      ayahs,
      label: label,
      saveData: s.ayahSaveData,
    );
    if (!context.mounted) return;
    if (failed == 0) {
      showSnack(context, context.tr('tarteel_rec_done', {'w': label}));
    } else if (failed > 0) {
      showSnack(
        context,
        context.tr('tarteel_rec_failed', {'n': context.num(failed)}),
      );
    }
  }

  Future<void> _pickSurah(BuildContext context) async {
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
            final got = AyahAudioStore.surahCount(reciter.id, i + 1);
            final all = QuranService.surah(i + 1).ayahCount;
            return ListTile(
              key: Key('rec_surah_${i + 1}'),
              title: Text(
                '${ctx.num(i + 1)}. ${ctx.surahName(i + 1, QuranService.surah(i + 1).name)}',
              ),
              trailing: got == all
                  ? const Icon(
                      Icons.download_done_rounded,
                      color: TarteelColors.green,
                    )
                  : Text('${ctx.num(got)}/${ctx.num(all)}'),
              onTap: () => Navigator.of(ctx).pop(i + 1),
            );
          },
        ),
      ),
    );
    if (n == null || !context.mounted) return;
    final c = QuranService.surah(n).ayahCount;
    await _get(
      context,
      PlayerService.rangeAyahs(n, 1, n, c),
      context.surahName(n, QuranService.surah(n).name),
    );
  }

  Future<void> _pickJuz(BuildContext context) async {
    final j = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => GridView.count(
        crossAxisCount: 6,
        shrinkWrap: true,
        padding: const EdgeInsets.all(12),
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        children: [
          for (var i = 1; i <= 30; i++)
            OutlinedButton(
              key: Key('rec_juz_$i'),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => Navigator.of(ctx).pop(i),
              child: Text(ctx.num(i)),
            ),
        ],
      ),
    );
    if (j == null || !context.mounted) return;
    final ((fs, fa), (ts, ta)) = tarteelJuzRange(j);
    await _get(
      context,
      PlayerService.rangeAyahs(fs, fa, ts, ta),
      context.tr('tarteel_rec_juz_n', {'n': context.num(j)}),
    );
  }

  /// التنزيل: نافذة صغيرة بيها سورة، جزء، أو المصحف كله
  Future<void> _downloadMenu(BuildContext context) async {
    final pick = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: Key('rec_get_surah_${reciter.id}'),
              leading: const Icon(Icons.download_rounded),
              title: Text(ctx.tr('tarteel_rec_get_surah')),
              onTap: () => Navigator.pop(ctx, 'surah'),
            ),
            ListTile(
              key: Key('rec_get_juz_${reciter.id}'),
              leading: const Icon(Icons.download_rounded),
              title: Text(ctx.tr('tarteel_rec_get_juz')),
              onTap: () => Navigator.pop(ctx, 'juz'),
            ),
            ListTile(
              key: Key('rec_get_all_${reciter.id}'),
              leading: const Icon(Icons.cloud_download_outlined),
              title: Text(ctx.tr('tarteel_rec_get_all')),
              onTap: () => Navigator.pop(ctx, 'all'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || pick == null) return;
    if (pick == 'surah') return _pickSurah(context);
    if (pick == 'juz') return _pickJuz(context);
    final ok = await confirmAction(
      context,
      title: context.tr('tarteel_rec_get_all'),
      message: context.tr('tarteel_rec_get_all_msg'),
      confirmLabel: context.tr('confirm_yes'),
      cancelLabel: context.tr('confirm_no'),
      danger: false,
    );
    if (!ok || !context.mounted) return;
    await _get(
      context,
      PlayerService.rangeAyahs(1, 1, 114, 6),
      context.tr('tarteel_rec_whole'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final (count, _) = AyahAudioStore.usage(reciter.id);
    final chosen = s.ayahReciter == reciter.id;
    final all = count >= 6236;
    final surahs = [
      if (count > 0)
        for (var n = 1; n <= 114; n++)
          if (AyahAudioStore.surahCount(reciter.id, n) > 0) n,
    ];
    // علامات بدل الكلام (أحمد ٢٥ ك١): تنزيل، ومن ينزل تروح ويطلع مسح
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!all)
          IconButton(
            key: Key('rec_download_${reciter.id}'),
            tooltip: context.tr('download_surah'),
            icon: Icon(Icons.download_rounded, color: AppColors.primary),
            onPressed: () => _downloadMenu(context),
          ),
        if (count > 0)
          IconButton(
            key: Key('rec_delete_${reciter.id}'),
            tooltip: context.tr('tarteel_rec_delete_all'),
            icon: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
            onPressed: () async {
              final ok = await confirmDanger(
                context,
                titleKey: 'tarteel_rec_delete_all',
                messageKey: 'tarteel_rec_delete_all_msg',
              );
              if (ok) await AyahAudioStore.deleteReciter(reciter.id);
            },
          ),
      ],
    );
    final pickIcon = IconButton(
      key: Key('rec_choose_${reciter.id}'),
      tooltip: context.tr('ayah_reciter_choose'),
      icon: Icon(
        chosen ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: chosen ? TarteelColors.green : AppColors.textSoft,
        size: 28,
      ),
      onPressed: () => s.setAyahReciter(reciter.id),
    );
    final title = Text(
      reciter.name(s.language),
      style: TextStyle(
        fontSize: 18,
        fontWeight: chosen ? FontWeight.w800 : FontWeight.w600,
      ),
    );
    final sub = Text(
      reciter.country(s.language),
      style: TextStyle(color: AppColors.textSoft),
    );
    return Card(
      key: Key('rec_${reciter.id}'),
      child: surahs.isEmpty
          ? ListTile(
              contentPadding: const EdgeInsetsDirectional.only(
                start: 4,
                end: 4,
              ),
              leading: pickIcon,
              title: title,
              subtitle: sub,
              trailing: actions,
              onTap: () => s.setAyahReciter(reciter.id),
            )
          : ExpansionTile(
              tilePadding: const EdgeInsetsDirectional.only(start: 4, end: 4),
              leading: pickIcon,
              title: title,
              subtitle: sub,
              trailing: actions,
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              children: [
                for (final n in surahs)
                  ListTile(
                    key: Key('rec_has_${reciter.id}_$n'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      AyahAudioStore.surahCount(reciter.id, n) ==
                              QuranService.surah(n).ayahCount
                          ? Icons.download_done_rounded
                          : Icons.downloading_rounded,
                      color: TarteelColors.green,
                    ),
                    title: Text(
                      context.surahName(n, QuranService.surah(n).name),
                    ),
                    trailing: IconButton(
                      key: Key('rec_delete_surah_${reciter.id}_$n'),
                      tooltip: context.tr('tarteel_rec_delete_surah'),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                      ),
                      onPressed: () async {
                        final ok = await confirmDanger(
                          context,
                          titleKey: 'tarteel_rec_delete_surah',
                          messageKey: 'tarteel_rec_delete_surah_msg',
                        );
                        if (ok) {
                          await AyahAudioStore.deleteSurah(reciter.id, n);
                        }
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}
