import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../data/kids.dart';
import '../../l10n/strings.dart';
import '../../services/feel_service.dart';
import '../../services/player_service.dart';
import '../../services/prayer_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/jood_art.dart';
import '../quran/verse_sheet.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// «ركن الأطفال»: أقسام كبيرة وملوّنة، خط كبير، ورسوم مرسومة بالكود.
/// كلشي اختياري، وكل حديث أو دعاء بيه مصدره.
class KidsScreen extends StatelessWidget {
  const KidsScreen({super.key});

  static const sections = <(String, IconData)>[
    ('wudu', Icons.water_drop_rounded),
    ('prayer', Icons.self_improvement_rounded),
    ('surahs', Icons.menu_book_rounded),
    ('pillars', Icons.mosque_rounded),
    ('duas', Icons.front_hand_rounded),
    ('prophets', Icons.groups_rounded),
    ('stars', Icons.star_rounded),
  ];

  static Widget screenFor(String id) => switch (id) {
    'wudu' => const KidStepsScreen(
      titleKey: 'kid_wudu',
      steps: kWuduSteps,
      proofs: kWuduProofs,
      color: Color(0xFF5DADE2),
    ),
    'prayer' => const KidStepsScreen(
      titleKey: 'kid_prayer',
      steps: kPrayerSteps,
      proofs: kPrayerProofs,
      color: Color(0xFF58D68D),
      showRakaat: true,
    ),
    'surahs' => const KidSurahsScreen(),
    'pillars' => const KidPillarsScreen(),
    'duas' => const KidDuasScreen(),
    'prophets' => const KidProphetsScreen(),
    _ => const KidStarsScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('kid_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 28),
        children: [
          const KidBanner(),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: .92,
            children: [
              for (var i = 0; i < sections.length; i++)
                _KidTile(
                  key: ValueKey('kid_tile_${sections[i].$1}'),
                  id: sections[i].$1,
                  look: AppScope.of(context).kidsLook,
                  label: context.tr('kid_${sections[i].$1}'),
                  icon: sections[i].$2,
                  color: kKidColors[i % kKidColors.length],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => screenFor(sections[i].$1),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('kid_parents_note'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

/// لوحة الترحيب: هلال ونجوم مرسومة بالكود
class KidBanner extends StatelessWidget {
  const KidBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 150),
        child: Stack(
          children: [
            Positioned.fill(
              child: switch (AppScope.of(context).kidsLook) {
                'icons' => const CustomPaint(painter: _SkyPainter()),
                final look => CustomPaint(
                  key: ValueKey('kid_banner_$look'),
                  painter: KidBannerArtPainter(
                    night: look == 'night',
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  ),
                ),
              },
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 90, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('kid_hello'),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('kid_hello_sub'),
                    style: const TextStyle(fontSize: 17, color: Colors.white),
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

class _SkyPainter extends CustomPainter {
  const _SkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6C5CE7), Color(0xFF48C9B0)],
        ).createShader(r),
    );
    // تلال ناعمة
    final hill = Path()
      ..moveTo(0, size.height * .82)
      ..quadraticBezierTo(
        size.width * .3,
        size.height * .62,
        size.width * .6,
        size.height * .8,
      )
      ..quadraticBezierTo(
        size.width * .85,
        size.height * .92,
        size.width,
        size.height * .74,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hill, Paint()..color = Colors.white.withValues(alpha: .18));
    // الهلال (بطرف المكان، يمين بالعربي ويسار بالإنكليزي ما يفرق)
    final c = Offset(size.width * .86, size.height * .3);
    final moon = Path()
      ..addOval(Rect.fromCircle(center: c, radius: 26))
      ..fillType = PathFillType.evenOdd;
    final cut = Path()
      ..addOval(Rect.fromCircle(center: c + const Offset(-11, -7), radius: 23));
    canvas.drawPath(
      Path.combine(PathOperation.difference, moon, cut),
      Paint()..color = const Color(0xFFFFE082),
    );
    // نجوم
    final star = Paint()..color = Colors.white.withValues(alpha: .9);
    final rnd = math.Random(7);
    for (var i = 0; i < 9; i++) {
      final p = Offset(
        size.width * (.45 + rnd.nextDouble() * .5),
        size.height * (.08 + rnd.nextDouble() * .5),
      );
      _star(canvas, p, 2.5 + rnd.nextDouble() * 3, star);
    }
  }

  static void _star(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * .45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _KidTile extends StatelessWidget {
  const _KidTile({
    super.key,
    required this.id,
    required this.look,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String id;
  final String look;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: AppColors.dark ? .28 : .2),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (look == 'icons')
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 32),
                )
              else
                KidArt(id: id, color: color, night: look == 'night', size: 78),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// نص دليل ومصدره
class KidProofBox extends StatelessWidget {
  const KidProofBox(this.proof, {super.key});
  final KidProof proof;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            proof.quote ? '«${proof.text}»' : proof.text,
            textDirection: TextDirection.rtl,
            style: TextStyle(fontSize: 16, height: 1.8, color: AppColors.text),
          ),
          const SizedBox(height: 4),
          Text(
            proof.source,
            textDirection: TextDirection.rtl,
            style: TextStyle(fontSize: 13, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

/// نص عربي كبير (ذكر أو دعاء) بإطار ملوّن
class KidSay extends StatelessWidget {
  const KidSay(this.text, {super.key, this.color, this.size = 24});
  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.withValues(alpha: .5), width: 1.4),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: AppTheme.duaFont,
          fontSize: size,
          height: 1.9,
          color: AppColors.text,
        ),
      ),
    );
  }
}

// ───────────────────── الخطوات (الوضوء والصلاة) ─────────────────────

class KidStepsScreen extends StatefulWidget {
  const KidStepsScreen({
    super.key,
    required this.titleKey,
    required this.steps,
    required this.proofs,
    required this.color,
    this.showRakaat = false,
  });
  final String titleKey;
  final List<KidStep> steps;
  final List<KidProof> proofs;
  final Color color;
  final bool showRakaat;

  @override
  State<KidStepsScreen> createState() => _KidStepsScreenState();
}

class _KidStepsScreenState extends State<KidStepsScreen> {
  final _page = PageController();
  int _i = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _go(int i) {
    _page.animateToPage(
      i,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.steps;
    final total = steps.length + 1; // آخر صفحة: المصادر
    final last = _i == total - 1;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr(widget.titleKey))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (_i + 1) / total,
                minHeight: 10,
                color: widget.color,
                backgroundColor: widget.color.withValues(alpha: .15),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: total,
              onPageChanged: (i) => setState(() => _i = i),
              itemBuilder: (_, i) => i < steps.length
                  ? _StepPage(
                      n: i + 1,
                      step: steps[i],
                      color:
                          kKidColors[(i + (widget.showRakaat ? 1 : 0)) %
                              kKidColors.length],
                    )
                  : _SourcesPage(
                      proofs: widget.proofs,
                      showRakaat: widget.showRakaat,
                    ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('kid_prev'),
                      onPressed: _i == 0 ? null : () => _go(_i - 1),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      child: Text(
                        context.tr('kid_prev'),
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('kid_next'),
                      onPressed: last
                          ? () => Navigator.of(context).maybePop()
                          : () => _go(_i + 1),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        backgroundColor: widget.color,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        context.tr(
                          last
                              ? 'kid_done'
                              : (_i == steps.length - 1
                                    ? 'kid_sources'
                                    : 'kid_next'),
                        ),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  const _StepPage({required this.n, required this.step, required this.color});
  final int n;
  final KidStep step;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      children: [
        Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .2),
                  shape: BoxShape.circle,
                ),
                child: Icon(step.icon, size: 76, color: color),
              ),
              PositionedDirectional(
                top: -4,
                start: -4,
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: color,
                  child: Text(
                    context.num(n),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          context.tr(step.key),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            height: 1.5,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        if (step.say != null) ...[
          const SizedBox(height: 20),
          Text(
            context.tr('kid_say'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
          const SizedBox(height: 8),
          KidSay(
            step.say!,
            color: color,
            size: step.say!.length > 80 ? 20 : 26,
          ),
        ],
      ],
    );
  }
}

class _SourcesPage extends StatelessWidget {
  const _SourcesPage({required this.proofs, required this.showRakaat});
  final List<KidProof> proofs;
  final bool showRakaat;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      children: [
        if (showRakaat) ...[
          Text(
            context.tr('kid_rakaat'),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < kRakaat.length; i++)
                Container(
                  width: 104,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: kKidColors[i].withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        context.tr('prayer_${kRakaat[i].$1}'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        context.num(kRakaat[i].$2),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: kKidColors[i],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('kid_rakaat_note'),
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          context.tr('kid_sources'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        for (final p in proofs) KidProofBox(p),
      ],
    );
  }
}

// ───────────────────── السور القصيرة ─────────────────────

class KidSurahsScreen extends StatelessWidget {
  const KidSurahsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('kid_surahs'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        children: [
          for (var i = 0; i < kKidSurahs.length; i++)
            Card(
              child: ListTile(
                key: ValueKey('kid_surah_${kKidSurahs[i]}'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: CircleAvatar(
                  radius: 24,
                  backgroundColor: kKidColors[i % kKidColors.length],
                  child: Text(
                    context.num(i + 1),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                title: Text(
                  'سورة ${QuranService.surah(kKidSurahs[i]).name}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                subtitle: Text(
                  context.tr('kid_ayat', {
                    'n': context.num(
                      QuranService.surah(kKidSurahs[i]).ayahCount,
                    ),
                  }),
                  style: const TextStyle(fontSize: 15),
                ),
                trailing: Icon(
                  Icons.play_circle_fill_rounded,
                  size: 40,
                  color: kKidColors[i % kKidColors.length],
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => KidSurahScreen(
                      surah: kKidSurahs[i],
                      color: kKidColors[i % kKidColors.length],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// سورة كاملة بخط كبير، ويا زر سماع وتكرار للحفظ
class KidSurahScreen extends StatefulWidget {
  const KidSurahScreen({super.key, required this.surah, required this.color});
  final int surah;
  final Color color;

  @override
  State<KidSurahScreen> createState() => _KidSurahScreenState();
}

class _KidSurahScreenState extends State<KidSurahScreen> {
  /// كم مرة تتكرر كل آية (١ أو ٣)
  int _each = 1;

  /// تكرار السورة كلها بلا توقف
  bool _loop = false;

  Future<void> _play() async {
    final s = AppScope.read(context);
    final n = QuranService.surah(widget.surah).ayahCount;
    try {
      await PlayerService.playAyahs(
        ayahReciterById(s.ayahReciter),
        widget.surah,
        1,
        n,
        ayahRepeat: _each,
        rangeRepeat: _loop ? 0 : 1,
        saveData: s.ayahSaveData,
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final sura = QuranService.surah(widget.surah);
    final rec = ayahReciterById(s.ayahReciter);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text('سورة ${sura.name}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  if (widget.surah != 1 && widget.surah != 9)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        QuranService.basmala,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppTheme.quranFont,
                          fontFamilyFallback: AppTheme.quranFallback,
                          fontSize: 24,
                          color: widget.color,
                        ),
                      ),
                    ),
                  for (var a = 1; a <= sura.ayahCount; a++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: ValueListenableBuilder<(int, int)?>(
                        valueListenable: PlayerService.playingAyah,
                        builder: (_, p, _) {
                          final on = p == (widget.surah, a);
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: on
                                  ? widget.color.withValues(alpha: .18)
                                  : null,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              AppTheme.qt(
                                '${QuranService.verse(widget.surah, a, stripBasmala: true)} ﴿${context.num(a)}﴾',
                              ),
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: AppTheme.quranFont,
                                fontFamilyFallback: AppTheme.quranFallback,
                                fontSize: 28,
                                height: 2,
                                color: AppColors.text,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const Key('kid_play'),
            onPressed: _play,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(58),
              backgroundColor: widget.color,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 32),
            label: Text(
              context.tr('kid_listen'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 1, label: Text(context.tr('kid_each_1'))),
              ButtonSegment(value: 3, label: Text(context.tr('kid_each_3'))),
            ],
            selected: {_each},
            onSelectionChanged: (v) => setState(() => _each = v.first),
          ),
          SwitchListTile(
            key: const Key('kid_loop'),
            value: _loop,
            onChanged: (v) => setState(() => _loop = v),
            title: Text(
              context.tr('kid_loop'),
              style: const TextStyle(fontSize: 17),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () => pickAyahReciter(context),
                  icon: const Icon(Icons.record_voice_over, size: 18),
                  label: Text(
                    '${context.tr('ayah_reciter')}: ${rec.name(s.language)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              IconButton(
                tooltip: context.tr('kid_stop'),
                onPressed: PlayerService.stop,
                icon: const Icon(Icons.stop_circle_rounded, size: 32),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────── أركان الإسلام والإيمان ─────────────────────

class KidPillarsScreen extends StatelessWidget {
  const KidPillarsScreen({super.key});

  Widget _group(
    BuildContext context,
    String titleKey,
    List<(String, IconData)> items,
    KidProof proof,
    int colorShift,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
          child: Text(
            context.tr(titleKey),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
        for (var i = 0; i < items.length; i++)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kKidColors[(i + colorShift) % kKidColors.length]
                  .withValues(alpha: .18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor:
                      kKidColors[(i + colorShift) % kKidColors.length],
                  child: Text(
                    context.num(i + 1),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr(items[i].$1),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ),
                Icon(
                  items[i].$2,
                  size: 30,
                  color: kKidColors[(i + colorShift) % kKidColors.length],
                ),
              ],
            ),
          ),
        KidProofBox(proof),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('kid_pillars'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: [
          _group(context, 'kid_islam', kIslamPillars, kIslamProof, 0),
          _group(context, 'kid_iman', kImanPillars, kImanProof, 3),
        ],
      ),
    );
  }
}

// ───────────────────── أدعية يومية ─────────────────────

class KidDuasScreen extends StatelessWidget {
  const KidDuasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('kid_duas'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: [
          for (var i = 0; i < kKidDuas.length; i++)
            Card(
              key: ValueKey('kid_dua_${kKidDuas[i].id}'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          kKidDuas[i].icon,
                          size: 30,
                          color: kKidColors[i % kKidColors.length],
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.tr(kKidDuas[i].key),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    KidSay(
                      kKidDuas[i].text,
                      color: kKidColors[i % kKidColors.length],
                      size: kKidDuas[i].text.length > 60 ? 21 : 26,
                    ),
                    if (kKidDuas[i].extra != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        kKidDuas[i].extra!,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppTheme.duaFont,
                          fontSize: 18,
                          height: 1.7,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      kKidDuas[i].source,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────── الأنبياء ─────────────────────

class KidProphetsScreen extends StatelessWidget {
  const KidProphetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).language;
    String name((String, String, String) p) => switch (lang) {
      'en' => p.$2,
      'tr' => p.$3,
      _ => p.$1,
    };
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('kid_prophets'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        children: [
          Text(
            context.tr('kid_prophets_intro'),
            style: TextStyle(fontSize: 17, color: AppColors.text),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < kProphets.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: kKidColors[i % kKidColors.length].withValues(
                      alpha: .2,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: kKidColors[i % kKidColors.length],
                        child: Text(
                          context.num(i + 1),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          name(kProphets[i]),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const KidProofBox(
            KidProof(kProphetsSource, 'من القرآن الكريم', quote: false),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('kid_prophets_note'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

// ───────────────────── نجومي اليوم ─────────────────────

class KidStarsScreen extends StatelessWidget {
  const KidStarsScreen({super.key, this.now});

  /// للفحص
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final key = kidsDayKey(now ?? PrayerService.now());
    final done = s.kidsDoneFor(key);
    final count = kKidStars.where((x) => done.contains(x.$1)).length;
    final all = count == kKidStars.length;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('kid_stars'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF4D03F).withValues(alpha: .22),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 0; i < kKidStars.length; i++)
                      Icon(
                        i < count
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 38,
                        color: const Color(0xFFF5B041),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  all
                      ? context.tr('kid_stars_all')
                      : context.tr('kid_stars_count', {
                          'n': context.num(count),
                          'm': context.num(kKidStars.length),
                        }),
                  key: const Key('kid_stars_count'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < kKidStars.length; i++)
            Card(
              child: InkWell(
                key: ValueKey('kid_star_${kKidStars[i].$1}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  FeelService.tick(s.tasbeehHaptic);
                  s.toggleKids(key, kKidStars[i].$1);
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        kKidStars[i].$2,
                        size: 32,
                        color: kKidColors[i % kKidColors.length],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.tr('kid_s_${kKidStars[i].$1}'),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      Icon(
                        done.contains(kKidStars[i].$1)
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 40,
                        color: const Color(0xFFF5B041),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            context.tr('kid_stars_note'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}
