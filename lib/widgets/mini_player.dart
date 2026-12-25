import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/player_service.dart';
import '../theme/app_theme.dart';

/// شريط التشغيل الصغير: يظهر فوق الشريط السفلي لما تشتغل تلاوة أو إذاعة
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, this.titleSlot});

  /// بالمصحف اسم السورة مكتوب فوق، فبمكانه بالشريط زر «التفسير»
  /// (أحمد ٢٥ ك١: «السوره مكتوبه فوك ليش مكتوبة جوه»)
  final Widget? titleSlot;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<NowPlaying?>(
      valueListenable: PlayerService.now,
      builder: (context, np, _) {
        if (np == null) return const SizedBox.shrink();
        // بالعربي الأزرار تنقلب: "السابق" يمين
        final rtl = Directionality.of(context) == TextDirection.rtl;
        return Material(
          color: AppColors.primarySoft,
          child: SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
              child: Row(
                children: [
                  // بالمصحف (titleSlot): بس «التفسير» والأزرار، بلا دائرة ولا اسم
                  // (أحمد ٢٥ ك١: «شيله الاسم وشيل دائره جوزية لي بصفها»)
                  if (titleSlot == null) ...[
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.accent,
                      child: Icon(
                        np.isLive ? Icons.sensors : Icons.graphic_eq,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        titleSlot ??
                            Text(
                              np.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                        if (titleSlot == null)
                          Text(
                            np.isLive ? context.tr('live_now') : np.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSoft,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!np.isLive)
                    IconButton(
                      tooltip: context.tr('player_prev'),
                      icon: Icon(
                        rtl
                            ? Icons.skip_next_rounded
                            : Icons.skip_previous_rounded,
                      ),
                      onPressed: PlayerService.previous,
                    ),
                  StreamBuilder<PlayerState>(
                    stream: PlayerService.player.playerStateStream,
                    builder: (context, snap) {
                      final st = snap.data;
                      final loading =
                          st?.processingState == ProcessingState.loading ||
                          st?.processingState == ProcessingState.buffering;
                      if (loading) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          ),
                        );
                      }
                      final playing = st?.playing ?? false;
                      return IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        tooltip: context.tr(
                          playing ? 'player_pause' : 'player_play',
                        ),
                        icon: Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: AppColors.white,
                        ),
                        onPressed: PlayerService.toggle,
                      );
                    },
                  ),
                  if (!np.isLive)
                    IconButton(
                      tooltip: context.tr('player_next'),
                      icon: Icon(
                        rtl
                            ? Icons.skip_previous_rounded
                            : Icons.skip_next_rounded,
                      ),
                      onPressed: PlayerService.next,
                    ),
                  IconButton(
                    tooltip: context.tr('player_stop'),
                    icon: const Icon(Icons.stop_rounded, size: 30),
                    onPressed: PlayerService.stop,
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

/// شريط التشغيل لأي شاشة: يطلع بس إذا اكو صوت شغّال، حتى الإيقاف يكون
/// دائماً بنفس الشاشة اللي هو بيها (بدون ما يرجع لورا يدوّر عليه)
class PlayerBar extends StatelessWidget {
  const PlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<NowPlaying?>(
      valueListenable: PlayerService.now,
      builder: (context, np, _) => np == null
          ? const SizedBox.shrink()
          : const SafeArea(
              top: false,
              child: MiniPlayer(key: ValueKey('screen_player')),
            ),
    );
  }
}
