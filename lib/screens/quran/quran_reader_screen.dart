import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../l10n/strings.dart';
import '../../services/media_api.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/quran_text_api.dart';
import '../../services/tajweed.dart';
import 'tajweed_screen.dart';
import '../../services/settings_service.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/ayah_marker.dart';
import '../../widgets/common.dart';
import '../../widgets/quran_font_picker.dart';
import '../audio/listen_screen.dart';
import 'verse_sheet.dart';

/// قارئ المصحف: صفحة صفحة (٦٠٤ صفحة)، ويحفظ آخر صفحة تلقائياً.
/// فيه: الوضع الليلي، لون الصفحة، إبقاء الشاشة شغالة، علامة، استماع، تفسير وترجمة.
class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({super.key, required this.initialPage});
  final int initialPage;
  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late final PageController _controller;
  late int _page;
  bool _wakeOn = false;
  Timer? _auto; // التصفح التلقائي
  Timer? _readTimer; // يحسب وقت القراءة لهدف اليوم
  int _readSecs = 0;

  @override
  void initState() {
    super.initState();
    _readTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _tickRead(),
    );
    _page = widget.initialPage.clamp(1, QuranService.totalPages);
    _controller = PageController(initialPage: _page - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = AppScope.read(context);
      s.setLastQuranPage(_page);
      s.recordKhatmaPage(_page);
      _syncLastAyah(s);
      _applyOrientation(s.quranOrientation);
      setState(() => _readSecs = s.quranReadToday());
    });
    PlayerService.playingAyah.addListener(_followAudio);
  }

  /// إذا آخر آية محفوظة مو بهاي الصفحة، نخليها أول آية بالصفحة
  void _syncLastAyah(SettingsService s) {
    if (s.lastQuranSurah > 0 &&
        QuranService.pageOf(s.lastQuranSurah, s.lastQuranAyah) == _page) {
      return;
    }
    final seg = QuranService.page(_page).first;
    s.setLastAyah(seg.surah, seg.start, notify: false);
  }

  /// المصحف يقلب ويا التلاوة آية بآية
  void _followAudio() {
    final a = PlayerService.playingAyah.value;
    if (a == null || !mounted) return;
    if (!AppScope.read(context).followAudio) return;
    final p = QuranService.pageOf(a.$1, a.$2);
    if (p != _page && _controller.hasClients) {
      _controller.animateToPage(
        p - 1,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncWakelock(AppScope.of(context).keepScreenOn);
  }

  /// يشغّل أو يوقف التصفح التلقائي
  Future<void> _toggleAuto() async {
    if (_auto != null) {
      _stopAuto();
      showSnack(context, context.tr('auto_turn_off'));
      return;
    }
    final s = AppScope.read(context);
    const options = [20, 30, 45, 60, 90, 120, 180];
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ctx.tr('auto_turn_title'),
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(ctx.tr('auto_turn_msg'), textAlign: TextAlign.center),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final o in options)
                    ChoiceChip(
                      label: Text(ctx.tr('auto_turn_secs', {'n': ctx.num(o)})),
                      selected: o == s.autoTurnSecs,
                      onSelected: (_) => Navigator.pop(ctx, o),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await s.setAutoTurnSecs(picked);
    _auto = Timer.periodic(Duration(seconds: picked), (_) {
      if (!_controller.hasClients || _page >= QuranService.totalPages) {
        _stopAuto();
        return;
      }
      _controller.nextPage(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
    WakelockPlus.enable().catchError((_) {});
    if (mounted) {
      setState(() {});
      showSnack(
        context,
        context.tr('auto_turn_on', {'n': context.num(picked)}),
      );
    }
  }

  void _stopAuto() {
    _auto?.cancel();
    _auto = null;
    if (!_wakeOn) WakelockPlus.disable().catchError((_) {});
    if (mounted) setState(() {});
  }

  void _syncWakelock(bool on) {
    if (on == _wakeOn) return;
    _wakeOn = on;
    (on ? WakelockPlus.enable() : WakelockPlus.disable()).catchError((_) {});
  }

  /// كل ١٠ ثواني والمصحف مفتوح قدامه نضيفها لوقت القراءة
  void _tickRead() {
    if (!mounted) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final s = AppScope.read(context);
    final before = s.quranReadToday();
    final now = before + 10;
    s.saveQuranRead(now);
    setState(() => _readSecs = now);
    final goal = s.quranGoalMin * 60;
    if (goal > 0 && before < goal && now >= goal) {
      showSnack(context, context.tr('quran_goal_done'));
    }
  }

  /// اتجاه الشاشة بالمصحف بس؛ باقي التطبيق يبقى عمودي
  static void _applyOrientation(String mode) {
    SystemChrome.setPreferredOrientations(switch (mode) {
      'portrait' => [DeviceOrientation.portraitUp],
      'landscape' => [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
      _ => [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
    });
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _readTimer?.cancel();
    _auto?.cancel();
    if (_wakeOn || _auto != null) WakelockPlus.disable().catchError((_) {});
    PlayerService.playingAyah.removeListener(_followAudio);
    _controller.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _page = index + 1);
    final s = AppScope.read(context);
    s.setLastQuranPage(_page);
    s.recordKhatmaPage(_page);
    _syncLastAyah(s);
  }

  Future<void> _toggleBookmark() async {
    final s = AppScope.read(context);
    if (s.isBookmarked(_page)) {
      await s.removeBookmark(_page);
      if (mounted) showSnack(context, context.tr('bookmark_removed'));
    } else {
      final seg = QuranService.page(_page).first;
      await s.addBookmark(
        QuranBookmark(_page, seg.surah, seg.start, DateTime.now()),
      );
      if (mounted) showSnack(context, context.tr('bookmark_added'));
    }
  }

  /// يشغّل السورة الحالية بصوت القارئ المختار
  Future<void> _listen() async {
    final s = AppScope.read(context);
    final surah = QuranService.page(_page).first.surah;
    if (s.reciterId == null) {
      final go = await confirmAction(
        context,
        title: context.tr('choose_reciter_title'),
        message: context.tr('choose_reciter_msg'),
        confirmLabel: context.tr('choose_reciter_go'),
        cancelLabel: context.tr('confirm_no'),
        danger: false,
      );
      if (go && mounted) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const ListenScreen()));
      }
      return;
    }
    try {
      final all = await MediaApi.reciters();
      final r = all.firstWhere((x) => x.id == s.reciterId);
      final m = r.moshafs.firstWhere(
        (x) => x.id == s.moshafId,
        orElse: () => r.defaultMoshaf,
      );
      if (!m.surahs.contains(surah)) {
        if (mounted) showSnack(context, context.tr('surah_not_with_reciter'));
        return;
      }
      await PlayerService.playSurah(r, m, surah);
      if (mounted) {
        showSnack(context, context.tr('now_listening', {'name': r.name}));
      }
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  void _viewSettings() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => const _ViewSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pal = s.mushafNight
        ? kMushafNight
        : kMushafColors[s.mushafColor.clamp(0, kMushafColors.length - 1)];
    final first = QuranService.page(_page).first;
    final surahName = QuranService.surah(first.surah).name;
    final marked = s.isBookmarked(_page);
    return Scaffold(
      backgroundColor: pal.background,
      appBar: AppBar(
        title: Text(
          context.surahName(first.surah, surahName),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (s.hasStopMark &&
              QuranService.pageOf(s.stopSurah, s.stopAyah) != _page)
            IconButton(
              tooltip: context.tr('stop_mark_go'),
              icon: const Icon(Icons.bookmark_added),
              onPressed: () => _controller.jumpToPage(
                QuranService.pageOf(s.stopSurah, s.stopAyah) - 1,
              ),
            ),
          IconButton(
            tooltip: context.tr('listen'),
            icon: const Icon(Icons.headphones),
            onPressed: _listen,
          ),
          IconButton(
            tooltip: context.tr(marked ? 'bookmark_remove' : 'bookmark_add'),
            icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _toggleBookmark,
          ),
          IconButton(
            tooltip: context.tr('view_settings'),
            icon: const Icon(Icons.tune),
            onPressed: _viewSettings,
          ),
        ],
        bottom: s.quranGoalMin > 0
            ? _ReadGoalBar(
                secs: _readSecs,
                goalMin: s.quranGoalMin,
                color: s.mushafNight ? pal.bannerText : AppColors.accent,
              )
            : null,
      ),
      body: Directionality(
        // المصحف دائماً من اليمين لليسار حتى لو الواجهة إنكليزية
        textDirection: TextDirection.rtl,
        child: PageView.builder(
          controller: _controller,
          itemCount: QuranService.totalPages,
          onPageChanged: _onPageChanged,
          itemBuilder: (context, index) => _MushafPage(
            page: index + 1,
            // الطباعة الكبيرة: خط أكبر وكلمات أقل بكل سطر
            fontSize: s.quranLargePrint
                ? (s.quranFontSize * 1.45).clamp(36, 70).toDouble()
                : s.quranFontSize,
            palette: pal,
            tajweed: s.tajweedColors,
          ),
        ),
      ),
      bottomNavigationBar: Container(
        color: s.mushafNight ? pal.banner : AppColors.primary,
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          10 + MediaQuery.of(context).padding.bottom,
        ),
        child: Row(
          children: [
            Icon(
              marked ? Icons.bookmark : Icons.menu_book,
              color: AppColors.accent,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                context.tr('page_n', {'n': context.num(_page)}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: context.tr(
                _auto == null ? 'auto_turn' : 'auto_turn_stop',
              ),
              visualDensity: VisualDensity.compact,
              icon: Icon(
                _auto == null
                    ? Icons.play_circle_outline_rounded
                    : Icons.pause_circle_filled_rounded,
                color: AppColors.accent,
                size: 30,
              ),
              onPressed: _toggleAuto,
            ),
            const SizedBox(width: 4),
            Text(
              context.tr('juz_n', {
                'n': context.num(QuranService.juzOfPage(_page)),
              }),
              maxLines: 1,
              style: const TextStyle(color: Color(0xFFFCEBC4), fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}

/// إعدادات العرض: حجم الخط، الوضع الليلي، لون الصفحة، الشاشة شغالة، الترجمة
class _ViewSettingsSheet extends StatelessWidget {
  const _ViewSettingsSheet();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('font_size'),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: context.tr('font_smaller'),
                  icon: const Icon(Icons.text_decrease),
                  onPressed: () => s.setQuranFontSize(s.quranFontSize - 2),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: context.tr('font_bigger'),
                  icon: const Icon(Icons.text_increase),
                  onPressed: () => s.setQuranFontSize(s.quranFontSize + 2),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('large_print')),
              subtitle: Text(context.tr('large_print_hint')),
              secondary: const Icon(Icons.format_size),
              value: s.quranLargePrint,
              onChanged: s.setQuranLargePrint,
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('ayah_marker'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (v, k) in const [
                  ('frame', 'ayah_marker_frame'),
                  ('maroon', 'ayah_marker_maroon'),
                  ('bronze', 'ayah_marker_bronze'),
                  ('classic', 'ayah_marker_classic'),
                ])
                  ChoiceChip(
                    label: Text(context.tr(k)),
                    selected: s.ayahMarker == v,
                    onSelected: (_) => s.setAyahMarker(v),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('quran_goal'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in const [0, 5, 10, 15, 20, 30])
                  ChoiceChip(
                    label: Text(
                      m == 0
                          ? context.tr('quran_goal_off')
                          : context.tr('quran_goal_min', {'n': context.num(m)}),
                    ),
                    selected: s.quranGoalMin == m,
                    onSelected: (_) => s.setQuranGoalMin(m),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const QuranFontPicker(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('night_mode')),
              subtitle: AppColors.dark
                  ? Text(context.tr('night_mode_app_on'))
                  : null,
              secondary: const Icon(Icons.dark_mode),
              value: s.mushafNight,
              onChanged: AppColors.dark ? null : s.setNightMode,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('tajweed_colors')),
              subtitle: Text(context.tr('tajweed_colors_hint')),
              secondary: const Icon(Icons.palette_outlined),
              value: s.tajweedColors,
              onChanged: s.setTajweedColors,
            ),
            if (s.tajweedColors)
              Wrap(
                spacing: 8,
                children: [
                  for (final (v, k) in const [
                    (true, 'tajweed_calm'),
                    (false, 'tajweed_vivid'),
                  ])
                    ChoiceChip(
                      label: Text(context.tr(k)),
                      selected: s.tajweedCalm == v,
                      onSelected: (_) => s.setTajweedCalm(v),
                    ),
                ],
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TajweedScreen()),
                ),
                icon: const Icon(Icons.school_outlined),
                label: Text(context.tr('tajweed_lessons')),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('keep_screen_on')),
              secondary: const Icon(Icons.light_mode),
              value: s.keepScreenOn,
              onChanged: s.setKeepScreenOn,
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('quran_rotation'),
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in const ['auto', 'portrait', 'landscape'])
                  ChoiceChip(
                    avatar: Icon(
                      m == 'auto'
                          ? Icons.screen_rotation
                          : m == 'portrait'
                          ? Icons.stay_current_portrait
                          : Icons.stay_current_landscape,
                      size: 18,
                    ),
                    label: Text(context.tr('rot_$m')),
                    selected: s.quranOrientation == m,
                    onSelected: (_) {
                      s.setQuranOrientation(m);
                      _QuranReaderScreenState._applyOrientation(m);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('mushaf_color'),
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (var i = 0; i < kMushafColors.length; i++)
                  _ColorDot(
                    palette: kMushafColors[i],
                    selected: !s.mushafNight && s.mushafColor == i,
                    onTap: () {
                      s.setMushafColor(i);
                      if (s.nightMode) s.setNightMode(false);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('tap_verse_hint'),
              style: TextStyle(color: AppColors.textSoft, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.palette,
    required this.selected,
    required this.onTap,
  });
  final MushafPalette palette;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: palette.page,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.primary : palette.frame,
                width: selected ? 4 : 2,
              ),
            ),
            child: selected
                ? Icon(Icons.check, color: AppColors.primary)
                : null,
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(palette.nameKey),
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _MushafPage extends StatefulWidget {
  const _MushafPage({
    required this.page,
    required this.fontSize,
    required this.palette,
    required this.tajweed,
  });
  final int page;
  final double fontSize;
  final MushafPalette palette;
  final bool tajweed;
  @override
  State<_MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<_MushafPage> {
  final List<TapGestureRecognizer> _recognizers = [];
  // نص المصحف الملوّن لكل سورة بالصفحة (ينجاب مرة وينحفظ)
  final Map<int, List<String>> _tajweed = {};
  bool _tajweedError = false;

  @override
  void initState() {
    super.initState();
    _loadTajweed();
  }

  @override
  void didUpdateWidget(covariant _MushafPage old) {
    super.didUpdateWidget(old);
    if (widget.tajweed && !old.tajweed) _loadTajweed();
  }

  Future<void> _loadTajweed() async {
    if (!widget.tajweed) return;
    for (final seg in QuranService.page(widget.page)) {
      if (_tajweed.containsKey(seg.surah)) continue;
      try {
        final list = await QuranTextApi.surah(Tajweed.edition, seg.surah);
        if (!mounted) return;
        setState(() => _tajweed[seg.surah] = list);
      } catch (_) {
        if (mounted) setState(() => _tajweedError = true);
      }
    }
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _verseActions(int surahNo, int ayah) {
    final s = AppScope.read(context);
    s.setLastAyah(surahNo, ayah, notify: false);
    setState(() {});
    final text = QuranService.verse(surahNo, ayah, stripBasmala: true);
    final reference = QuranService.reference(surahNo, ayah, ayah);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => VerseSheet(
        surah: surahNo,
        ayah: ayah,
        text: text,
        reference: reference,
        onShare: (btnCtx) async {
          await ShareService.shareText(btnCtx, '﴿$text﴾', reference: reference);
          if (ctx.mounted) Navigator.pop(ctx);
        },
        onCopy: () async {
          await Clipboard.setData(ClipboardData(text: '﴿$text﴾\n[$reference]'));
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) showSnack(context, context.tr('verse_copied'));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<(int, int)?>(
    valueListenable: PlayerService.playingAyah,
    builder: (context, playing, _) => _buildPage(context, playing),
  );

  Widget _buildPage(BuildContext context, (int, int)? playing) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    final pal = widget.palette;
    final s = AppScope.read(context);
    final dark = pal.page.computeLuminance() < 0.3;

    final segments = QuranService.page(widget.page);
    final children = <Widget>[];
    for (final seg in segments) {
      if (seg.start == 1) {
        children.add(
          _SurahBanner(name: QuranService.surah(seg.surah).name, palette: pal),
        );
        if (seg.surah != 1 && seg.surah != 9) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                QuranService.basmala,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.quranFont,
                  fontSize: widget.fontSize,
                  color: pal.text,
                ),
              ),
            ),
          );
        }
      }
      final spans = <InlineSpan>[];
      for (var a = seg.start; a <= seg.end; a++) {
        final r = TapGestureRecognizer()
          ..onTap = () => _verseActions(seg.surah, a);
        _recognizers.add(r);
        // الآية اللي تنقرى هسه تتلوّن، وآخر آية وقفت عندها عليها لون خفيف
        final isPlaying =
            playing != null && playing.$1 == seg.surah && playing.$2 == a;
        final isLast =
            s.isStopMark(seg.surah, a) ||
            (s.lastQuranSurah == seg.surah && s.lastQuranAyah == a);
        final bg = isPlaying
            ? pal.frame.withValues(alpha: 0.28)
            : isLast
            ? pal.frame.withValues(alpha: 0.10)
            : null;
        final tj = widget.tajweed ? _tajweed[seg.surah] : null;
        if (tj != null && a - 1 < tj.length) {
          var pieces = Tajweed.parse(tj[a - 1]);
          if (a == 1 && seg.surah != 1 && Tajweed.startsWithBasmala(pieces)) {
            pieces = Tajweed.stripBasmala(pieces);
          }
          // الحرف الملوّن: من تضغطه يطلع شرح الحكم ومثاله
          final ruleTaps = <String, TapGestureRecognizer>{};
          for (final p in pieces) {
            final rule = p.rule;
            TapGestureRecognizer? rr;
            if (rule != null) {
              rr = ruleTaps.putIfAbsent(rule.code, () {
                final t = TapGestureRecognizer()
                  ..onTap = () => showTajweedRuleSheet(
                    context,
                    rule,
                    onVerse: () => _verseActions(seg.surah, a),
                  );
                _recognizers.add(t);
                return t;
              });
            }
            spans.add(
              TextSpan(
                text: p.text,
                recognizer: rr ?? r,
                style: TextStyle(
                  color: p.rule?.colorOn(dark),
                  backgroundColor: bg,
                ),
              ),
            );
          }
        } else {
          spans.add(
            TextSpan(
              text: QuranService.verse(seg.surah, a, stripBasmala: true),
              recognizer: r,
              style: bg == null ? null : TextStyle(backgroundColor: bg),
            ),
          );
        }
        final stopHere = s.isStopMark(seg.surah, a);
        if (s.ayahMarker == 'classic') {
          spans.add(
            TextSpan(
              text: ' ﴿${Arabic.digits(a)}﴾ ',
              style: TextStyle(color: pal.frame, fontWeight: FontWeight.w700),
              recognizer: r,
            ),
          );
        } else {
          // إطار دائري مزخرف، وعلامة التوقف تطلع بنفس الإطار مع كتاب مفتوح
          final markerColor = switch (s.ayahMarker) {
            'maroon' =>
              dark ? const Color(0xFFE08A8A) : const Color(0xFF8E2A2A),
            'bronze' =>
              dark ? const Color(0xFFD4A877) : const Color(0xFF9A6A3A),
            _ => pal.frame,
          };
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: () => _verseActions(seg.surah, a),
                child: Semantics(
                  label: stopHere ? context.tr('stop_mark') : Arabic.digits(a),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.fontSize * 0.12,
                    ),
                    child: AyahMarker(
                      number: a,
                      size: widget.fontSize * 1.25,
                      color: markerColor,
                      pageColor: pal.page,
                      stop: stopHere,
                      oval: s.ayahMarker == 'bronze',
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        // علامة التوقف بالشكل الكلاسيكي: شارة صغيرة بعد رقم الآية
        if (stopHere && s.ayahMarker == 'classic') {
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Semantics(
                label: context.tr('stop_mark'),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: pal.frame,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.bookmark,
                    size: widget.fontSize * 0.7,
                    color: pal.page,
                  ),
                ),
              ),
            ),
          );
        }
      }
      children.add(
        Text.rich(
          TextSpan(children: spans),
          textAlign: s.quranLargePrint ? TextAlign.center : TextAlign.justify,
          style: TextStyle(
            fontFamily: AppTheme.quranFont,
            fontSize: widget.fontSize,
            height: s.quranLargePrint ? 2.3 : 2.1,
            color: pal.text,
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: pal.page,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.frame, width: 1.5),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.tajweed && _tajweedError && _tajweed.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  context.tr('tajweed_need_net'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: pal.text.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ...children,
            const SizedBox(height: 10),
            Text(
              context.tr('tap_verse_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: pal.text.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahBanner extends StatelessWidget {
  const _SurahBanner({required this.name, required this.palette});
  final String name;
  final MushafPalette palette;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: palette.banner,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.frame, width: 2),
      ),
      child: Text(
        'سُورَةُ $name',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: AppTheme.duaFont,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: palette.bannerText,
        ),
      ),
    );
  }
}

/// شريط هدف القراءة تحت العنوان: "هدف القراءة ٢/٥ دقائق" مع حلقة صغيرة وخط تقدّم
class _ReadGoalBar extends StatelessWidget implements PreferredSizeWidget {
  const _ReadGoalBar({
    required this.secs,
    required this.goalMin,
    required this.color,
  });
  final int secs;
  final int goalMin;
  final Color color;

  @override
  Size get preferredSize => const Size.fromHeight(34);

  @override
  Widget build(BuildContext context) {
    final goal = goalMin * 60;
    final p = goal == 0 ? 0.0 : (secs / goal).clamp(0.0, 1.0);
    final done = p >= 1;
    final mins = (secs ~/ 60).clamp(0, goalMin);
    return SizedBox(
      height: 34,
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: done
                        ? Icon(Icons.check_circle, size: 16, color: color)
                        : CircularProgressIndicator(
                            value: p,
                            strokeWidth: 2.4,
                            color: color,
                            backgroundColor: color.withValues(alpha: 0.25),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      context.tr('quran_goal_bar', {
                        'done': context.num(mins),
                        'goal': context.num(goalMin),
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
          LinearProgressIndicator(
            value: p,
            minHeight: 3,
            color: color,
            backgroundColor: Colors.white.withValues(alpha: 0.15),
          ),
        ],
      ),
    );
  }
}
