import 'package:material_ui/material_ui.dart';

import '../../data/friday_sunan.dart';
import '../../l10n/strings.dart';
import '../../services/feel_service.dart';
import '../../services/prayer_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../adhkar/adhkar_menu_screen.dart';
import '../quran/quran_reader_screen.dart';
import '../tasbeeh_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// «سنن يوم الجمعة»: قائمة بالترتيب من مغرب الخميس لمغرب الجمعة.
/// كل سنّة يأشّر عليها من يسويها، والعلامات ترجع فاضية كل جمعة جديدة.
/// كلها اختيارية، وكل سنّة تنفتح وتطلع دليلها ومصدرها.
class FridayScreen extends StatelessWidget {
  const FridayScreen({super.key, this.now});

  /// للفحص: وقت ثابت بدل الوقت الحقيقي
  final DateTime? now;

  static const _phaseKeys = {
    FridayPhase.allDay: 'fri_ph_all',
    FridayPhase.fajr: 'fri_ph_fajr',
    FridayPhase.morning: 'fri_ph_morning',
    FridayPhase.jumuah: 'fri_ph_jumuah',
    FridayPhase.afterAsr: 'fri_ph_asr',
  };

  /// المرحلة اللي احنا بيها هسه (إذا بوقت الجمعة)
  static FridayPhase? currentPhase(
    DateTime n,
    FridayWindow w,
    Map<PrayerName, DateTime> t,
  ) {
    if (!w.active) return null;
    if (n.isBefore(t[PrayerName.fajr]!)) return FridayPhase.allDay;
    if (n.isBefore(t[PrayerName.sunrise]!)) return FridayPhase.fajr;
    if (n.isBefore(t[PrayerName.dhuhr]!)) return FridayPhase.morning;
    if (n.isBefore(t[PrayerName.asr]!)) return FridayPhase.jumuah;
    return FridayPhase.afterAsr;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final n = now ?? PrayerService.now();
    final w = FridayWindow.of(
      n,
      (d) => PrayerService.forDate(d, s).times[PrayerName.maghrib]!,
    );
    final times = PrayerService.forDate(w.friday, s).times;
    final phase = currentPhase(n, w, times);
    final done = s.fridayDoneFor(w.key);
    final count = kFridaySunan.where((x) => done.contains(x.id)).length;

    String? timeFor(FridayPhase p) => switch (p) {
      FridayPhase.allDay => null,
      FridayPhase.fajr => context.time(times[PrayerName.fajr]!),
      FridayPhase.morning => context.time(times[PrayerName.sunrise]!),
      FridayPhase.jumuah => context.time(times[PrayerName.dhuhr]!),
      FridayPhase.afterAsr => context.tr('fri_until', {
        'a': context.time(times[PrayerName.asr]!),
        'm': context.time(times[PrayerName.maghrib]!),
      }),
    };

    final children = <Widget>[
      _Header(window: w, count: count, total: kFridaySunan.length),
      _Proof(kFridayVirtue, highlight: true),
    ];
    FridayPhase? last;
    for (final x in kFridaySunan) {
      if (x.phase != last) {
        last = x.phase;
        final t = timeFor(x.phase);
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              t == null
                  ? context.tr(_phaseKeys[x.phase]!)
                  : '${context.tr(_phaseKeys[x.phase]!)} · $t',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        );
      }
      children.add(
        _SunnahCard(
          key: ValueKey('fri_${x.id}'),
          sunnah: x,
          done: done.contains(x.id),
          enabled: w.active,
          now: phase == x.phase && x.phase != FridayPhase.allDay,
          onToggle: () {
            if (!w.active) {
              showSnack(context, context.tr('fri_not_yet'));
              return;
            }
            FeelService.tick(s.tasbeehHaptic);
            s.toggleFriday(w.key, x.id);
          },
        ),
      );
    }
    children
      ..add(
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
          child: Text(
            context.tr('fri_caution'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      )
      ..add(const _Proof(kFridayCaution))
      ..add(
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Text(
            context.tr('fri_note'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
        ),
      );

    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('fri_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: children,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.window,
    required this.count,
    required this.total,
  });
  final FridayWindow window;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final all = count == total;
    final w = window;
    final status = w.active
        ? context.tr('fri_active', {'t': context.time(w.end)})
        : context.tr('fri_starts', {
            'd': context.tr('fri_thursday'),
            't': context.time(w.start),
          });
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: total == 0 ? 0 : count / total,
                      strokeWidth: 8,
                      backgroundColor: AppColors.primary.withValues(
                        alpha: 0.12,
                      ),
                      color: all ? AppColors.accent : AppColors.primary,
                    ),
                  ),
                  FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        context.tr('goals_count', {
                          'n': context.num(count),
                          'm': context.num(total),
                        }),
                        key: const Key('fri_count'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(all ? 'fri_all_done' : 'fri_title'),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    status,
                    style: TextStyle(fontSize: 15, color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SunnahCard extends StatelessWidget {
  const _SunnahCard({
    super.key,
    required this.sunnah,
    required this.done,
    required this.enabled,
    required this.now,
    required this.onToggle,
  });
  final FridaySunnah sunnah;
  final bool done;
  final bool enabled;
  final bool now;
  final VoidCallback onToggle;

  void _act(BuildContext context) {
    final nav = Navigator.of(context);
    switch (sunnah.action) {
      case 'kahf':
        nav.push(
          MaterialPageRoute(
            builder: (_) => QuranReaderScreen(
              initialPage: QuranService.firstPageOf(18),
              surah: 18,
            ),
          ),
        );
      case 'salawat':
        nav.push(
          MaterialPageRoute(
            builder: (_) => const TasbeehScreen(initialKey: 'salawat'),
          ),
        );
      case 'duas':
        AdhkarMenuScreen.open(context, 'chosen_duas');
    }
  }

  @override
  Widget build(BuildContext context) {
    final x = sunnah;
    return Card(
      shape: now
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.accent, width: 1.6),
            )
          : null,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Checkbox(
            value: done,
            onChanged: (_) => onToggle(),
            activeColor: AppColors.primary,
            side: enabled
                ? null
                : BorderSide(color: AppColors.textSoft.withValues(alpha: .4)),
          ),
          trailing: Icon(x.icon, color: AppColors.primaryMid),
          title: Text(
            context.tr(x.titleKey),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: done ? AppColors.textSoft : AppColors.text,
              decoration: done ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(x.descKey),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
              if (now)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    context.tr('fri_now'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                ),
            ],
          ),
          childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          children: [
            for (final p in x.proofs) _Proof(p, inCard: true),
            if (x.action != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextButton.icon(
                    key: Key('fri_act_${x.id}'),
                    onPressed: () => _act(context),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text(context.tr('fri_act_${x.action}')),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// نص الدليل بالعربي ومصدره
class _Proof extends StatelessWidget {
  const _Proof(this.proof, {this.highlight = false, this.inCard = false});
  final FridayProof proof;
  final bool highlight;
  final bool inCard;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '«${proof.text}»',
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontSize: highlight ? 18 : 17,
            height: 1.8,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          proof.source,
          textDirection: TextDirection.rtl,
          style: TextStyle(fontSize: 13, color: AppColors.textSoft),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inCard ? 12 : 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: highlight ? .08 : .05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: body,
      ),
    );
  }
}
