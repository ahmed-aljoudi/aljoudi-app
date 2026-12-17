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
import '../../widgets/rainbow_picker.dart';
import '../../widgets/ayah_marker.dart';
import '../../widgets/common.dart';
import '../../widgets/quran_font_picker.dart';
import '../audio/listen_screen.dart';
import 'verse_sheet.dart';

/// قارئ المصحف: صفحة صفحة (٦٠٤ صفحة)، ويحفظ آخر صفحة تلقائياً.
/// فيه: الوضع الليلي، لون الصفحة، إبقاء الشاشة شغالة، علامة، استماع، تفسير وترجمة.
class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({super.key, required this.initialPage, this.surah});
  final int initialPage;

  /// إذا انفتح من قائمة السور: رقم السورة. وإذا خيار «السورة لوحدها» شغال
  /// تنعرض هي بس، بدون السور اللي وياها بنفس صفحة المصحف.
  final int? surah;
  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late final PageController _controller;

  /// وضع التمرير العمودي: قائمة صفحات تنزل لتحت بدل القلب
  final ScrollController _scroll = ScrollController();
  final GlobalKey _listKey = GlobalKey();
  final Map<int, GlobalKey> _itemKeys = {};
  bool _jumping = false;
  bool get _scrollMode => AppScope.read(context).quranScroll;
  late int _page;
  bool _wakeOn = false;
  Timer? _auto; // التصفح التلقائي
  Timer? _readTimer; // يحسب وقت القراءة لهدف اليوم
  int _readSecs = 0;

  /// الأشرطة والأزرار ظاهرة؟ (بوضع الشاشة الكاملة تختفي، وتطلع بدكّة)
  bool _chrome = true;
  Timer? _hideTimer;

  /// السورة المعروضة لوحدها (null = المصحف كامل صفحة صفحة)
  int? _only;
  int get _base => _only == null ? 1 : QuranService.firstPageOf(_only!);
  int get _count => _only == null
      ? QuranService.totalPages
      : QuranService.lastPageOf(_only!) - _base + 1;

  /// رقم الصفحة بالـ PageView، أو null إذا الصفحة برا السورة المعروضة
  int? _indexOf(int page) {
    final i = page - _base;
    return i >= 0 && i < _count ? i : null;
  }

  /// أول قطعة بالصفحة (من السورة المعروضة إذا السورة لوحدها)
  PageSegment get _firstSeg {
    final segs = QuranService.page(_page);
    if (_only == null) return segs.first;
    return segs.firstWhere((x) => x.surah == _only, orElse: () => segs.first);
  }

  @override
  void initState() {
    super.initState();
    _readTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _tickRead(),
    );
    _only = widget.surah;
    _page = widget.initialPage.clamp(_base, _base + _count - 1);
    _controller = PageController(initialPage: _page - _base);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = AppScope.read(context);
      if (_only != null && !s.quranSurahAlone) _setAlone(false);
      s.setLastQuranPage(_page);
      s.recordKhatmaPage(_page);
      _syncLastAyah(s);
      _applyOrientation(s.quranOrientation);
      if (s.quranScroll) _goTo(_page);
      // أول ما ينفتح: الأزرار تبين شوية حتى يعرف وين هي، وبعدين تختفي
      if (s.quranFullScreen) _scheduleHide();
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
    final seg = _firstSeg;
    s.setLastAyah(seg.surah, seg.start, notify: false);
  }

  /// وضع الشاشة الكاملة: نخفي أشرطة الموبايل والتطبيق
  void _setChrome(bool show) {
    _hideTimer?.cancel();
    if (mounted) setState(() => _chrome = show);
    if (show) {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      final s = AppScope.read(context);
      // ما نخفي إذا نافذة الإعدادات أو غيرها مفتوحة فوك المصحف
      if (s.quranFullScreen && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _setChrome(false);
      } else if (s.quranFullScreen) {
        _scheduleHide();
      }
    });
  }

  /// دكّة على الشاشة: تطلع الأزرار أو تخفيها
  void _onScreenTap() {
    if (!AppScope.read(context).quranFullScreen) return;
    if (_chrome) {
      _setChrome(false);
    } else {
      _setChrome(true);
      _scheduleHide();
    }
  }

  /// يبدّل بين السورة لوحدها والمصحف كامل، ويبقى بنفس الصفحة
  void _setAlone(bool alone) {
    final next = alone ? widget.surah : null;
    if (next == _only) return;
    setState(() {
      _only = next;
      _page = _page.clamp(_base, _base + _count - 1);
    });
    _itemKeys.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(_page));
  }

  /// يروح لصفحة بأي وضع (قلب أو تمرير)
  void _goTo(int page, {bool animate = false}) {
    final i = _indexOf(page);
    if (i == null || !mounted) return;
    if (!_scrollMode) {
      if (!_controller.hasClients) return;
      if (animate) {
        _controller.animateToPage(
          i,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      } else {
        _controller.jumpToPage(i);
      }
      return;
    }
    _scrollToIndex(i, animate);
  }

  /// بالتمرير: الصفحات اللي ما انبنت بعد ما نعرف طولها، فنقرّب وبعدين نضبط
  Future<void> _scrollToIndex(int i, bool animate) async {
    _jumping = true;
    try {
      for (var tries = 0; tries < 8; tries++) {
        if (!mounted || !_scroll.hasClients) return;
        final ctx = _itemKeys[i]?.currentContext;
        if (ctx != null && ctx.mounted) {
          await Scrollable.ensureVisible(
            ctx,
            duration: animate
                ? const Duration(milliseconds: 400)
                : Duration.zero,
          );
          break;
        }
        final pos = _scroll.position;
        final total = pos.maxScrollExtent + pos.viewportDimension;
        final est = total * i / _count;
        pos.jumpTo(est.clamp(0.0, pos.maxScrollExtent));
        await WidgetsBinding.instance.endOfFrame;
      }
    } finally {
      _jumping = false;
    }
    if (mounted && _page != i + _base) _onPageChanged(i);
  }

  /// بالتمرير: الصفحة اللي فوك الشاشة هي الصفحة الحالية
  void _updateVisiblePage() {
    if (_jumping) return;
    final list = _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (list == null || !list.attached) return;
    final line = list.localToGlobal(Offset.zero).dy + 80;
    int? best;
    _itemKeys.forEach((i, k) {
      final b = k.currentContext?.findRenderObject() as RenderBox?;
      if (b == null || !b.attached || !b.hasSize) return;
      final y = b.localToGlobal(Offset.zero).dy;
      if (y <= line && y + b.size.height > line) best = i;
    });
    final found = best;
    if (found != null && found + _base != _page) _onPageChanged(found);
  }

  /// يبدّل بين قلب الصفحات والتمرير، ويبقى بنفس الصفحة
  void _setScroll(bool v) {
    final s = AppScope.read(context);
    if (v == s.quranScroll) return;
    s.setQuranScroll(v);
    _itemKeys.clear();
    if (_auto != null) _stopAuto();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(_page));
  }

  /// يفتح السورة اللي بعدها لوحدها
  void _nextSurah() {
    final n = (_only ?? 0) + 1;
    if (n > 114) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => QuranReaderScreen(
          initialPage: QuranService.firstPageOf(n),
          surah: n,
        ),
      ),
    );
  }

  /// المصحف يقلب ويا التلاوة آية بآية
  void _followAudio() {
    final a = PlayerService.playingAyah.value;
    if (a == null || !mounted) return;
    if (!AppScope.read(context).followAudio) return;
    final p = QuranService.pageOf(a.$1, a.$2);
    if (p != _page && _indexOf(p) != null) _goTo(p, animate: true);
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
      if (_scrollMode) {
        // بالتمرير: ينزل شاشة إلا شوية كل مرة
        if (!_scroll.hasClients ||
            _scroll.offset >= _scroll.position.maxScrollExtent - 1) {
          _stopAuto();
          return;
        }
        final pos = _scroll.position;
        _scroll.animateTo(
          (pos.pixels + pos.viewportDimension * 0.85).clamp(
            0.0,
            pos.maxScrollExtent,
          ),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOut,
        );
        return;
      }
      if (!_controller.hasClients || _page >= _base + _count - 1) {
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
    _hideTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    _readTimer?.cancel();
    _auto?.cancel();
    if (_wakeOn || _auto != null) WakelockPlus.disable().catchError((_) {});
    PlayerService.playingAyah.removeListener(_followAudio);
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _page = index + _base);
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
      final seg = _firstSeg;
      await s.addBookmark(
        QuranBookmark(_page, seg.surah, seg.start, DateTime.now()),
      );
      if (mounted) showSnack(context, context.tr('bookmark_added'));
    }
  }

  /// يشغّل السورة الحالية بصوت القارئ المختار
  Future<void> _listen() async {
    final s = AppScope.read(context);
    final surah = _firstSeg.surah;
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
      builder: (ctx) => _ViewSettingsSheet(
        onScroll: _setScroll,
        onFullScreen: (v) {
          AppScope.read(context).setQuranFullScreen(v);
          _setChrome(true);
          if (v) _scheduleHide();
        },
        onSurahAlone: widget.surah == null
            ? null
            : (v) {
                AppScope.read(context).setQuranSurahAlone(v);
                _setAlone(v);
              },
      ),
    );
  }

  Widget _page_(
    SettingsService s,
    MushafPalette pal,
    int index, {
    bool scroll = false,
  }) => _MushafPage(
    key: ValueKey('${_only ?? 0}-${index + _base}-$scroll'),
    page: index + _base,
    onlySurah: _only,
    scroll: scroll,
    onNextSurah: _only != null && _only! < 114 ? _nextSurah : null,
    // الطباعة الكبيرة: خط أكبر وكلمات أقل بكل سطر
    fontSize: s.quranLargePrint
        ? (s.quranFontSize * 1.45).clamp(36, 70).toDouble()
        : s.quranFontSize,
    palette: pal,
    tajweed: s.tajweedColors,
  );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pal = s.mushafNight ? kMushafNight : s.mushafPalette;
    final first = _firstSeg;
    final stopIndex = _indexOf(QuranService.pageOf(s.stopSurah, s.stopAyah));
    final surahName = QuranService.surah(first.surah).name;
    final marked = s.isBookmarked(_page);
    final showBars = !s.quranFullScreen || _chrome;
    return Scaffold(
      backgroundColor: pal.background,
      appBar: !showBars
          ? null
          : AppBar(
              title: Text(
                context.surahName(first.surah, surahName),
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                if (s.hasStopMark &&
                    stopIndex != null &&
                    stopIndex != _page - _base)
                  IconButton(
                    tooltip: context.tr('stop_mark_go'),
                    icon: const Icon(Icons.bookmark_added),
                    onPressed: () => _goTo(stopIndex + _base),
                  ),
                IconButton(
                  tooltip: context.tr('listen'),
                  icon: const Icon(Icons.headphones),
                  onPressed: _listen,
                ),
                IconButton(
                  tooltip: context.tr(
                    marked ? 'bookmark_remove' : 'bookmark_add',
                  ),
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
      body: GestureDetector(
        // دكّة على مكان فاضي: تطلع الأزرار أو تخفيها (الدكّة على آية تفتح الآية)
        behavior: HitTestBehavior.translucent,
        onTap: _onScreenTap,
        child: SafeArea(
          top: !showBars,
          bottom: false,
          child: Directionality(
            // المصحف دائماً من اليمين لليسار حتى لو الواجهة إنكليزية
            textDirection: TextDirection.rtl,
            child: s.quranScroll
                ? NotificationListener<ScrollNotification>(
                    onNotification: (_) {
                      _updateVisiblePage();
                      return false;
                    },
                    child: ListView.builder(
                      key: _listKey,
                      controller: _scroll,
                      itemCount: _count,
                      itemBuilder: (context, index) => KeyedSubtree(
                        key: _itemKeys.putIfAbsent(index, GlobalKey.new),
                        child: _page_(s, pal, index, scroll: true),
                      ),
                    ),
                  )
                : PageView.builder(
                    controller: _controller,
                    itemCount: _count,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, index) => _page_(s, pal, index),
                  ),
          ),
        ),
      ),
      bottomNavigationBar: !showBars
          ? null
          : Container(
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
                    style: const TextStyle(
                      color: Color(0xFFFCEBC4),
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// إعدادات العرض: حجم الخط، الوضع الليلي، لون الصفحة، الشاشة شغالة، الترجمة
class _ViewSettingsSheet extends StatelessWidget {
  const _ViewSettingsSheet({
    required this.onFullScreen,
    required this.onScroll,
    this.onSurahAlone,
  });

  final ValueChanged<bool> onFullScreen;
  final ValueChanged<bool> onScroll;

  /// يطلع بس إذا السورة انفتحت من قائمة السور
  final ValueChanged<bool>? onSurahAlone;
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
            Text(
              context.tr('reading_mode'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  key: const ValueKey('mode_pages'),
                  avatar: const Icon(Icons.auto_stories_outlined, size: 18),
                  label: Text(context.tr('reading_mode_pages')),
                  selected: !s.quranScroll,
                  onSelected: (_) => onScroll(false),
                ),
                ChoiceChip(
                  key: const ValueKey('mode_scroll'),
                  avatar: const Icon(Icons.swap_vert, size: 18),
                  label: Text(context.tr('reading_mode_scroll')),
                  selected: s.quranScroll,
                  onSelected: (_) => onScroll(true),
                ),
              ],
            ),
            SwitchListTile(
              key: const ValueKey('tap_number_stop'),
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('tap_number_stop')),
              subtitle: Text(context.tr('tap_number_stop_sub')),
              secondary: const Icon(Icons.bookmark_add_outlined),
              value: s.quranTapNumberStop,
              onChanged: s.setQuranTapNumberStop,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('quran_full_screen')),
              subtitle: Text(context.tr('quran_full_screen_sub')),
              secondary: const Icon(Icons.fullscreen),
              value: s.quranFullScreen,
              onChanged: onFullScreen,
            ),
            if (onSurahAlone != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('surah_alone')),
                subtitle: Text(context.tr('surah_alone_sub')),
                secondary: const Icon(Icons.crop_portrait),
                value: s.quranSurahAlone,
                onChanged: onSurahAlone,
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
                _ColorDot(
                  key: const Key('mushaf_custom_dot'),
                  palette: s.mushafCustomColor == 0
                      ? customMushafPalette(const Color(0xFFFFFFFF))
                      : customMushafPalette(Color(s.mushafCustomColor)),
                  rainbow: true,
                  selected:
                      !s.mushafNight &&
                      s.mushafColor >= kMushafColors.length &&
                      s.mushafCustomColor != 0,
                  onTap: () async {
                    final picked = await showRainbowPicker(
                      context,
                      initial: s.mushafCustomColor == 0
                          ? kMushafColors.first.page
                          : Color(s.mushafCustomColor),
                      title: context.tr('mushaf_custom_title'),
                    );
                    if (picked == null) return;
                    await s.setMushafCustomColor(picked.toARGB32());
                    if (s.nightMode) await s.setNightMode(false);
                  },
                ),
              ],
            ),
            if (s.mushafColor != 0)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('mushaf_color_reset'),
                  onPressed: () => s.setMushafColor(0),
                  icon: const Icon(Icons.restart_alt),
                  label: Text(context.tr('color_reset')),
                ),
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
    super.key,
    required this.palette,
    required this.selected,
    required this.onTap,
    this.rainbow = false,
  });
  final MushafPalette palette;
  final bool selected;
  final VoidCallback onTap;

  /// دائرة "لونك": حلقة قوس قزح حواليها
  final bool rainbow;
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
              border: rainbow && !selected
                  ? null
                  : Border.all(
                      color: selected ? AppColors.primary : palette.frame,
                      width: selected ? 4 : 2,
                    ),
              gradient: rainbow && !selected
                  ? const SweepGradient(
                      colors: [
                        Color(0xFFE53935),
                        Color(0xFFFDD835),
                        Color(0xFF43A047),
                        Color(0xFF00ACC1),
                        Color(0xFF1E88E5),
                        Color(0xFF8E24AA),
                        Color(0xFFE53935),
                      ],
                    )
                  : null,
            ),
            child: selected
                ? Icon(Icons.check, color: AppColors.primary)
                : rainbow
                ? const Icon(Icons.palette_outlined, color: Colors.white)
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
    super.key,
    required this.page,
    required this.fontSize,
    required this.palette,
    required this.tajweed,
    this.onlySurah,
    this.onNextSurah,
    this.scroll = false,
  });
  final int page;

  /// بوضع التمرير: الصفحة بطولها الكامل وبلا تمرير داخلي
  final bool scroll;

  /// إذا مو null: نعرض قطعة هاي السورة بس من الصفحة
  final int? onlySurah;
  final VoidCallback? onNextSurah;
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
    for (final seg in _segments) {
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

  List<PageSegment> get _segments {
    final all = QuranService.page(widget.page);
    final only = widget.onlySurah;
    if (only == null) return all;
    final mine = all.where((x) => x.surah == only).toList();
    return mine.isEmpty ? all : mine;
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

  /// دكّة على رقم الآية: «وصلت هنا» (ودكّة ثانية تشيلها)
  Future<void> _numberTap(int surahNo, int ayah) async {
    final s = AppScope.read(context);
    if (!s.quranTapNumberStop) {
      _verseActions(surahNo, ayah);
      return;
    }
    HapticFeedback.selectionClick();
    final here = s.isStopMark(surahNo, ayah);
    final msg = here
        ? context.tr('stop_mark_removed')
        : context.tr('stop_mark_here', {'n': context.num(ayah)});
    if (here) {
      await s.clearStopMark();
    } else {
      await s.setStopMark(surahNo, ayah);
      await s.setLastAyah(surahNo, ayah, notify: false);
    }
    if (!mounted) return;
    setState(() {});
    showSnack(context, msg);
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

    final segments = _segments;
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
                QuranService.displayBasmala,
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
              text: QuranService.display(seg.surah, a, stripBasmala: true),
              recognizer: r,
              style: bg == null ? null : TextStyle(backgroundColor: bg),
            ),
          );
        }
        final stopHere = s.isStopMark(seg.surah, a);
        if (s.ayahMarker == 'classic') {
          final nr = TapGestureRecognizer()
            ..onTap = () => _numberTap(seg.surah, a);
          _recognizers.add(nr);
          spans.add(
            TextSpan(
              text: ' ﴿${Arabic.digits(a)}﴾ ',
              style: TextStyle(color: pal.frame, fontWeight: FontWeight.w700),
              recognizer: nr,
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
                onTap: () => _numberTap(seg.surah, a),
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

    final body = Column(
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
        // آخر صفحة من السورة المعروضة لوحدها: زر للسورة اللي بعدها
        if (widget.onNextSurah != null &&
            segments.last.surah == widget.onlySurah &&
            segments.last.end ==
                QuranService.surah(segments.last.surah).ayahCount)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Center(
              child: OutlinedButton.icon(
                onPressed: widget.onNextSurah,
                icon: const Icon(Icons.arrow_back),
                label: Text(
                  context.tr('next_surah', {
                    'name': context.surahName(
                      segments.last.surah + 1,
                      QuranService.surah(segments.last.surah + 1).name,
                    ),
                  }),
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Text(
          widget.scroll
              ? context.tr('page_n', {'n': context.num(widget.page)})
              : context.tr(
                  s.quranTapNumberStop ? 'tap_verse_hint2' : 'tap_verse_hint',
                ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: pal.text.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
    final deco = BoxDecoration(
      color: pal.page,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: pal.frame, width: 1.5),
    );
    if (widget.scroll) {
      return Container(
        margin: const EdgeInsets.fromLTRB(10, 5, 10, 5),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: deco,
        child: body,
      );
    }
    return Container(
      margin: const EdgeInsets.all(10),
      decoration: deco,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: body,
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
