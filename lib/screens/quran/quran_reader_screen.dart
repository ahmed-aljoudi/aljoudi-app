import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../data/adhkar_more.dart' show kInPrayer;
import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../widgets/mini_player.dart';
import '../../services/quran_service.dart';
import '../../services/quran_text_api.dart';
import '../../services/recite_session.dart';
import '../../services/recite_voice.dart';
import '../../services/system_service.dart';
import '../../services/tajweed_check/tajweed_checker.dart';
import '../../services/tarteel_model.dart';
import '../../services/tarteel_track_voice.dart';
import '../../services/voice_tape.dart';
import '../../services/tajweed.dart';
import 'recite_engine_screen.dart';
import '../audio/listen_screen.dart';
import '../../services/settings_service.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/rainbow_picker.dart';
import '../../widgets/ayah_marker.dart';
import '../../widgets/balanced_paragraph.dart';
import '../../widgets/common.dart';
import 'hifz_screen.dart' show hifzWords;
import '../tarteel/tarteel_play_sheet.dart';
import '../tarteel/tarteel_nav_sheet.dart';
import '../tarteel/tarteel_screens.dart';
import '../tarteel/tarteel_widgets.dart';
import 'verse_sheet.dart';
import '../../widgets/app_bar.dart';

/// قطع التسميع لصفحة: كلمات كل سورة بالصفحة ورا بعض، بنفس تقسيم العرض
/// (حتى كل كلمة تطلع بمكانها بالضبط).
List<ReciteChunk> reciteChunksFor(List<PageSegment> segments) => [
  for (final seg in segments)
    () {
      final words = <String>[];
      final ayahOf = <int>[];
      for (var a = seg.start; a <= seg.end; a++) {
        for (final w in hifzWords(
          QuranService.display(seg.surah, a, stripBasmala: true),
        )) {
          words.add(w);
          ayahOf.add(a);
        }
      }
      return ReciteChunk(
        surah: seg.surah,
        words: words,
        ayahOf: ayahOf,
        allowBasmala: seg.start == 1 && seg.surah != 1 && seg.surah != 9,
      );
    }(),
];

/// قارئ المصحف: صفحة صفحة (٦٠٤ صفحة)، ويحفظ آخر صفحة تلقائياً.
/// فيه: الوضع الليلي، لون الصفحة، إبقاء الشاشة شغالة، علامة، استماع، تفسير وترجمة.
class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({
    super.key,
    required this.initialPage,
    this.surah,
    this.tarteel = false,
    this.listenFrom,
    this.fromStopMark = false,
  });
  final int initialPage;

  /// انفتح من أيقونة «علامة التوقف»: يبين فوق الصفحة وين العلامة بالضبط
  final bool fromStopMark;

  /// «استمع ويا المصحف»: القارئ يبدي من هاي الآية ويكمل لآخر المصحف،
  /// والصفحة تقلب ويا الصوت والآية اللي تنقرا تتلوّن
  final (int, int)? listenFrom;

  /// قسم الترتيل: التسميع يبدي لوحده على كل صفحة، والكلمة اللي يقراها هسه
  /// خضرة والغلط أحمر، وشريط تحت بعدد الأغلاط والوقت والرجوع.
  final bool tarteel;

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

  /// الأشرطة والأزرار ظاهرة؟ (بوضع الشاشة الكاملة تختفي، وتطلع بدكّة)
  bool _chrome = true;
  Timer? _hideTimer;

  /// التسميع على الصفحة نفسها (null = مطفي)
  ReciteSession? _recite;
  int? _recitePage;

  /// «اسمع تلاوتك»: ملف صوت الجلسة الحالية، وآخر تلاوة انحفظت
  VoiceTape? _tape;
  String? _lastTape;
  AudioPlayer? _tapePlayer;
  bool _tapePlaying = false;

  /// تلميح خفيف: الكلمات المخفية تبين باهتة شوية
  bool _reciteFaint = false;

  /// الترتيل: كبسة مطوّلة تبيّن الصفحة كلها لحظة، وتلميح أول حرف
  bool _peek = false;
  bool _hintLetter = false;

  /// الترتيل: أبعد كلمة وصلها بالجلسة، وهل انحفظت بالسجل
  int _maxPos = 0;
  int _maxAyat = 0;
  bool _logged = false;

  /// الترتيل بوضع «استمع»: الصفحة ظاهرة والمقرئ يقرا
  bool _listenMode = false;

  /// الترتيل: الصفحة مخفية (امتحان) أو ظاهرة (متابعة)، ويبقى اختياره
  bool get _hidden => _settings?.tarteelHide ?? true;
  SettingsService? _settings;

  /// الترتيل: الشريط فوگ (معلومات الصفحة، البحث بالصوت، هدف اليوم، العلامة،
  /// الإعدادات) بنفس ترتيب المصحف المعلّم
  PreferredSizeWidget _tarteelAppBar(
    BuildContext context,
    SettingsService s,
    PageSegment first,
  ) {
    final r = _recite;
    return JAppBar(
      key: const Key('tarteel_appbar'),
      titleSpacing: 0,
      title: ListenableBuilder(
        listenable: r ?? ValueNotifier(0),
        builder: (context, _) {
          var surahNo = first.surah, ayah = first.start;
          if (r != null && r.total > 0) {
            (surahNo, ayah) = r.refAt(r.pos.clamp(0, r.total - 1));
          }
          return InkWell(
            key: const Key('tarteel_nav'),
            borderRadius: BorderRadius.circular(14),
            onTap: () async {
              await _recite?.pause();
              if (!context.mounted) return;
              final page = await showTarteelNav(context);
              if (page != null && mounted) _goTo(page);
            },
            // اسم السورة كامل (يصغر بدل ما ينقطع)، ودكّة عليه تختار سورة أو صفحة
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.surahName(
                            surahNo,
                            QuranService.surah(surahNo).name,
                          ),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.expand_more_rounded, size: 22),
                      ],
                    ),
                    Text(
                      r != null && r.listening
                          ? context.tr('tarteel_where_live', {
                              's': context.num(surahNo),
                              'a': context.num(ayah),
                            })
                          : context.tr('tarteel_where_page', {
                              'p': context.num(_page),
                              'j': context.num(QuranService.juzOfPage(_page)),
                            }),
                      maxLines: 1,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      // «المزيد» صار بمكان واحد بس: بالشريط الجوّه (طلب أحمد: لا تكرار).
      // الحفظ والإعدادات جواه بأسمائها، والبحث بدكّة اسم السورة.
      // تكبير وتصغير الخط بأسمائها (وبالإصبعين هم)
      actions: [
        _zoomButton(
          context,
          key: const Key('tarteel_zoom_in'),
          icon: Icons.zoom_in_rounded,
          label: context.tr('tarteel_zoom_in'),
          onTap: s.tarteelFontSize >= 40
              ? null
              : () => s.setTarteelFontSize(s.tarteelFontSize + 2),
        ),
        _zoomButton(
          context,
          key: const Key('tarteel_zoom_out'),
          icon: Icons.zoom_out_rounded,
          label: context.tr('tarteel_zoom_out'),
          onTap: s.tarteelFontSize <= 16
              ? null
              : () => s.setTarteelFontSize(s.tarteelFontSize - 2),
        ),
        if (_recite != null)
          TarteelMoreButton(
            session: _recite!,
            hintLetter: _hintLetter,
            onHintLetter: () => setState(() => _hintLetter = !_hintLetter),
            onEngine: _changeEngine,
            bookmarked: s.isBookmarked(_page),
            onBookmark: _toggleBookmark,
            onSettings: _viewSettings,
          ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _zoomButton(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
  }) => InkWell(
    key: key,
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  // الترتيل: تكبير وتصغير بالإصبعين. Listener ما ياخذ السحب من قلب الصفحات
  final Map<int, Offset> _fingers = {};
  double? _pinchStart, _pinchBase, _pinchSize;

  double _span() {
    final p = _fingers.values.toList();
    return (p[0] - p[1]).distance;
  }

  void _pinchDown(PointerDownEvent e) {
    _fingers[e.pointer] = e.position;
    if (_fingers.length == 2) {
      _pinchStart = _span();
      _pinchBase = AppScope.read(context).tarteelFontSize;
    }
  }

  void _pinchMove(PointerMoveEvent e) {
    if (!_fingers.containsKey(e.pointer)) return;
    _fingers[e.pointer] = e.position;
    final a = _pinchStart, b = _pinchBase;
    if (_fingers.length != 2 || a == null || b == null || a < 20) return;
    final v = (b * _span() / a / 2).round() * 2.0;
    final next = v.clamp(16, 40).toDouble();
    if (next != _pinchSize) setState(() => _pinchSize = next);
  }

  void _pinchUp(PointerEvent e) {
    _fingers.remove(e.pointer);
    if (_fingers.length < 2 && _pinchStart != null) {
      final v = _pinchSize;
      _pinchStart = null;
      _pinchBase = null;
      if (v != null) {
        unawaited(AppScope.read(context).setTarteelFontSize(v));
        setState(() => _pinchSize = null);
      }
    }
  }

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
    // القراءة العادية: الشريط الرفيع فوق يبين من البداية ويبقى، ودكّة تخفيه
    // (أحمد ٢٦ ك١ فكرة ٨: «موافق»). الاستماع ويا المصحف: الشاشة كلها للقرآن.
    _chrome = widget.tarteel || !_listening;
    _page = widget.initialPage.clamp(_base, _base + _count - 1);
    _controller = PageController(initialPage: _page - _base);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = AppScope.read(context);
      if (_only != null && !s.quranSurahAlone) _setAlone(false);
      // فتحها من «علامة التوقف» ما يغيّر «آخر صفحة» إلا لما يقلّب ويقرا
      if (!_listening && !widget.fromStopMark) {
        s.setLastQuranPage(_page);
        s.recordKhatmaPage(_page);
        _syncLastAyah(s);
      }
      _applyOrientation(s.quranOrientation);
      if (s.quranScroll) _goTo(_page);
      // الاستماع ويا المصحف: الشاشة كلها للقرآن، ودكّة خفيفة ترجّع الشريط
      if (!widget.tarteel && _listening) _setChrome(false);
      final lf = widget.listenFrom;
      if (lf != null) unawaited(_listenFrom(lf));
      // الترتيل: يجهّز التسميع، والمايك يشتغل لما هو يضغط عليه
      if (widget.tarteel) {
        _startRecite(listen: false);
        unawaited(_offerLive());
      }
    });
    PlayerService.playingAyah.addListener(_followAudio);
    PlayerService.isPlaying.addListener(_followAudio);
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
      final fs = !widget.tarteel || s.quranFullScreen;
      if (fs && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _setChrome(false);
      } else if (fs) {
        _scheduleHide();
      }
    });
  }

  /// دكّة على الشاشة: تطلع الأزرار أو تخفيها
  void _onScreenTap() {
    // الترتيل: حسب إعداد الشاشة الكاملة. المصحف والاستماع: دائماً
    if (widget.tarteel && !AppScope.read(context).quranFullScreen) return;
    if (_chrome) {
      _setChrome(false);
    } else {
      _setChrome(true);
      // القراءة العادية: يبقى الشريط لحد ما يدك مرة ثانية
      if (widget.tarteel || _listening) _scheduleHide();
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

  /// يسمع ويا المصحف (مو يقرا هو)
  bool get _listening =>
      widget.listenFrom != null ||
      (!widget.tarteel &&
          PlayerService.playingAyah.value != null &&
          PlayerService.isPlaying.value);

  /// المصحف يقلب ويا التلاوة آية بآية
  bool _wasListening = false;
  bool _stopChipGone = false;

  /// الصفحة بيها آية سجدة (علامة ۩ بنص المصحف نفسه، ١٥ موضع)
  bool _pageHasSajdah(int page) {
    if (page < 1 || page > 604) return false;
    for (final g in QuranService.page(page)) {
      for (var a = g.start; a <= g.end; a++) {
        if (QuranService.verse(g.surah, a).contains('\u06E9')) return true;
      }
    }
    return false;
  }

  Widget _sajdahChip() => Material(
    key: const ValueKey('sajdah_chip'),
    color: AppColors.primary,
    shape: const StadiumBorder(),
    elevation: 3,
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: _showSajdahDua,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          context.tr('sajdah_chip'),
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    ),
  );

  /// دعاء سجود التلاوة (حصن المسلم ٢١)، نفس نص الأذكار ومصدره
  void _showSajdahDua() {
    final duas = [
      for (final d in kInPrayer)
        if (d.title == 'دعاء سجود التلاوة') d,
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          key: const ValueKey('sajdah_sheet'),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'دعاء سجود التلاوة',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final d in duas) ...[
                const SizedBox(height: 14),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    d.text ?? '',
                    style: const TextStyle(fontSize: 21, height: 1.8),
                  ),
                ),
                if (d.instruction != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      d.instruction!,
                      style: TextStyle(color: AppColors.textSoft, fontSize: 14),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    d.source ?? '',
                    style: TextStyle(color: AppColors.textSoft, fontSize: 14),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _showStopChip(SettingsService s) =>
      widget.fromStopMark &&
      !_stopChipGone &&
      s.hasStopMark &&
      QuranService.pageOf(s.stopSurah, s.stopAyah) == _page;

  Widget _stopChip(SettingsService s) => Material(
    key: const ValueKey('stop_chip'),
    color: const Color(0xFFA8742F),
    shape: const StadiumBorder(),
    elevation: 3,
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: () => setState(() => _stopChipGone = true),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bookmark_added, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                context.tr('stop_chip', {
                  'surah': context.surahName(
                    s.stopSurah,
                    QuranService.surah(s.stopSurah).name,
                  ),
                  'n': context.num(s.stopAyah),
                }),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  void _followAudio() {
    final a = PlayerService.playingAyah.value;
    // بدأ أو وكف الاستماع: المصحف المكتوب يبدل المطبوع (ملاحظة أحمد ٢٤ ك١)
    if (mounted && _listening != _wasListening) {
      _wasListening = _listening;
      setState(() {});
    }
    if (a == null || !mounted) return;
    if (!AppScope.read(context).followAudio) return;
    final p = QuranService.pageOf(a.$1, a.$2);
    if (p != _page && _indexOf(p) != null) _goTo(p, animate: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings = AppScope.read(context);
    _syncWakelock(AppScope.of(context).keepScreenOn);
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
    PlayerService.isPlaying.removeListener(_followAudio);
    _logTarteel();
    final rr = _recite;
    if (widget.tarteel && rr != null && rr.total > 0 && rr.pos > 0) {
      // «قرأت مؤخرًا»: وين وقفت بالضبط
      final (su, ay) = rr.refAt(rr.pos.clamp(0, rr.total - 1));
      unawaited(_settings?.addTarteelRecent(_recitePage ?? _page, su, ay));
    }
    _recite?.dispose();
    unawaited(_closeTape());
    unawaited(_tapePlayer?.dispose());
    unawaited(_voice?.dispose());
    unawaited(_track?.dispose());
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    // يكمل يسمع بالصفحة الجاية إذا كان بالتسميع (حتى بين سكتة وسكتة،
    // أو لما خلصت الصفحة)، إلا إذا هو وقّفه
    final wasListening =
        (_recite?.listening ?? false) || (_recite?.keepOn ?? false);
    if (_recite != null && _recitePage != index + _base) _endRecite();
    setState(() => _page = index + _base);
    final s = AppScope.read(context);
    // «آخر صفحة» هي آخر صفحة قراها هو: الصفحات اللي تقلب ويا التلاوة
    // (الاستماع ويا المصحف) ما تتسجّل، مكان الاستماع ينحفظ وحده
    if (!_listening) {
      s.setLastQuranPage(_page);
      s.recordKhatmaPage(_page);
      _syncLastAyah(s);
    }
    // الترتيل: كل صفحة تنفتح إلها تسميعها، ويكمل يسمع إذا كان يسمع
    if (widget.tarteel && _recite == null && !_listenMode) {
      _startRecite(listen: wasListening);
    }
  }

  /// الترتيل: يحفظ الجلسة بالسجل (الوقت، الكلمات، الأغلاط) مرة وحدة
  void _logTarteel({bool pageDone = false}) {
    final r = _recite;
    final settings = _settings;
    if (!widget.tarteel || r == null || _logged || settings == null) return;
    final words = _maxPos;
    final ayat = _maxAyat;
    final secs = r.elapsed.inSeconds;
    if (words == 0 && secs < 5 && r.mistakeLog.isEmpty) return;
    _logged = true;
    final page = _recitePage ?? _page;
    unawaited(
      settings.tarteel.recordSession(
        now: DateTime.now(),
        page: page,
        secs: secs,
        words: words,
        ayat: ayat,
        mistakeWords: {
          for (final e in r.mistakeLog.entries) e.key: List.of(e.value),
        },
        pageDone: pageDone,
      ),
    );
  }

  /// قطع الصفحة الحالية (بالسورة المعروضة لوحدها إذا هيج)
  List<PageSegment> _segmentsOf(int page) {
    final all = QuranService.page(page);
    if (_only == null) return all;
    final mine = all.where((x) => x.surah == _only).toList();
    return mine.isEmpty ? all : mine;
  }

  /// يبدي التسميع على الصفحة اللي قدامه: الكلمات تختفي وتطلع وهو يقرأ
  /// نموذج ترتيل (بدون نت) إذا الشخص مختاره ونازل. واحد للشاشة كلها
  /// حتى ما ينقرى الملف من جديد بكل صفحة.
  ReciteVoice? _voice;
  String? _voicePath;
  TrackVoice? _track;
  bool _trackFailed = false;

  /// النموذج فهم كلام بهذي القراءة، أو ما فهم شي وبدّلنا لخدمة الموبايل
  bool _voiceProven = false;
  bool _voiceSilent = false;

  Future<ReciteVoice?> _reciteVoice() async {
    final s = AppScope.read(context);
    if (s.reciteEngine != 'tarteel') return null;
    // النموذج ما فهم شي بهذي القراءة: نكمل بخدمة الموبايل لآخرها
    if (_voiceSilent) return null;
    // الترتيل: المتابعة كلمة بكلمة بنموذج التجويد إذا نازل (اختياري)
    if (widget.tarteel &&
        s.tarteelLive &&
        !_trackFailed &&
        QuranReaderScreenDebug.voice == null &&
        (QuranReaderScreenDebug.trackReady ?? await TajweedFiles.ready())) {
      return _track ??= TrackVoice();
    }
    final path = await TarteelModels.pathIfReady(
      TarteelModels.byId(s.tarteelModel),
    );
    if (path == null) return null;
    if (_voice != null && _voicePath == path) return _voice;
    await _voice?.dispose();
    _voicePath = path;
    return _voice = (QuranReaderScreenDebug.voice ?? TarteelVoice.new)(path);
  }

  Future<void> _startRecite({bool listen = true}) async {
    _auto?.cancel();
    _auto = null;
    _logTarteel();
    _recite?.dispose();
    _recite = null;
    await _closeTape();
    final voice = await _reciteVoice();
    if (!mounted) return;
    final r = ReciteSession(reciteChunksFor(_segmentsOf(_page)), voice: voice)
      ..watchVoice = !_voiceProven
      ..onVoiceSilent = () => _voiceSilent = true;
    final s = AppScope.read(context);
    if (voice is TrackVoice) {
      // المتابعة ما ترجّع نص، فما نبدّل لخدمة الموبايل على السكوت
      voice.session = r;
      r.watchVoice = false;
    }
    if (widget.tarteel && s.tarteelSaveVoice && voice is TarteelVoice) {
      final tape = _tape = await VoiceTape.open(_page);
      voice.tape = tape;
      if (!mounted) return;
    } else if (widget.tarteel && s.tarteelSaveVoice && voice is TrackVoice) {
      final tape = _tape = await VoiceTape.open(_page);
      voice.tape = tape;
      if (!mounted) return;
    } else if (voice is TarteelVoice) {
      voice.tape = null;
    } else if (voice is TrackVoice) {
      voice.tape = null;
    }
    var recorded = false;
    _logged = false;
    _maxPos = 0;
    _maxAyat = 0;
    r.addListener(() {
      if (r.voiceHeard) _voiceProven = true;
      if (r.recitedWords > _maxPos) _maxPos = r.recitedWords;
      final ay = r.ayatCompleted;
      if (ay > _maxAyat) _maxAyat = ay;
      if (r.done && !recorded) {
        recorded = true;
        unawaited(_closeTape());
        s.recordRecitePage(DateTime.now());
        _logTarteel(pageDone: true);
      }
    });
    if (widget.tarteel) {
      final first = _segmentsOf(_page).first;
      unawaited(s.addTarteelRecent(_page, first.surah, first.start));
    }
    setState(() {
      _recite = r;
      _recitePage = _page;
    });
    _setChrome(true);
    if (!listen) return;
    await r.start();
    // النموذج ما اشتغل بهذا الموبايل: نرجع لخدمة الموبايل بالصفحات الجاية
    if (voice != null && r.voice == null) {
      if (voice is TrackVoice) {
        // المتابعة ما اشتغلت: الصفحات الجاية بنموذج ترتيل العادي
        _trackFailed = true;
        _track = null;
      } else {
        _voice = null;
        _voicePath = null;
      }
      unawaited(voice.dispose());
    }
  }

  /// يغيّر طريقة السماع وسط التسميع، والكلمات اللي طلعت تبقى
  Future<void> _changeEngine() async {
    final r = _recite;
    if (r == null) return;
    await r.pause();
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ReciteEngineScreen()));
    if (!mounted || _recite != r) return;
    r.voice = await _reciteVoice();
    if (mounted) setState(() {});
  }

  /// الترتيل: مرة وحدة على الواي فاي نقترح تنزيل المتابعة كلمة بكلمة
  /// (نموذج التجويد، ٢٥ ميغا تقريبًا). اختياري، وبدونه يبقى مثل قبل.
  Future<void> _offerLive() async {
    final s = AppScope.read(context);
    if (!s.tarteelLive ||
        s.tarteelLiveOffered ||
        s.reciteEngine != 'tarteel' ||
        QuranReaderScreenDebug.voice != null ||
        QuranReaderScreenDebug.trackReady != null) {
      return;
    }
    if (await TajweedFiles.ready()) return;
    if (!await SystemService.onWifi() || !mounted) return;
    await s.setTarteelLiveOffered();
    if (!mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('tarteel_live_offer'),
        title: Text(ctx.tr('tarteel_live_offer_title')),
        content: Text(
          ctx.tr('tarteel_live_offer_msg', {
            'mb': ctx.num(TajweedFiles.megabytes.round()),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('tarteel_base_offer_no')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('tarteel_live_offer_yes')),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    showSnack(context, context.tr('tarteel_live_downloading'));
    final err = await TajweedFiles.download();
    if (!mounted) return;
    if (err != null) {
      if (err != 'cancel') showSnack(context, context.tr('tarteel_err_$err'));
      return;
    }
    showSnack(context, context.tr('tarteel_live_ready'));
    // الصفحة تبدي من جديد بالمتابعة الجديدة (إذا بعده ما بدا يقرأ)
    if (_recite == null || !_recite!.listening) {
      await _startRecite(listen: false);
    }
  }

  /// يسكّر ملف التلاوة، ويحفظ مكانه حتى «اسمع تلاوتك» يشغّله
  Future<void> _closeTape() async {
    final t = _tape;
    if (t == null) return;
    _tape = null;
    final v = _voice;
    if (v is TarteelVoice && v.tape == t) v.tape = null;
    await t.close();
    if (!t.isEmpty && mounted) setState(() => _lastTape = t.file.path);
  }

  /// يشغّل أو يوقف آخر تلاوة انحفظت
  Future<void> _toggleTape() async {
    final path = _lastTape;
    if (path == null) return;
    final p = _tapePlayer ??= AudioPlayer()
      ..playerStateStream.listen((st) {
        final on =
            st.playing && st.processingState != ProcessingState.completed;
        if (mounted && on != _tapePlaying) setState(() => _tapePlaying = on);
      });
    if (_tapePlaying) {
      await p.stop();
      return;
    }
    final vol = AppScope.read(context).quranVolume;
    await _recite?.pause();
    await PlayerService.stop();
    try {
      await p.setFilePath(path);
      await p.setVolume(vol);
      unawaited(p.play());
    } catch (_) {
      if (mounted) showSnack(context, context.tr('tarteel_voice_missing'));
    }
  }

  void _endRecite() {
    final r = _recite;
    if (r == null) return;
    unawaited(_closeTape());
    _logTarteel();
    setState(() {
      _recite = null;
      _recitePage = null;
    });
    r.dispose();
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

  void _viewSettings() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => MushafViewSettings(
        onScroll: _setScroll,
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
    fontSize: widget.tarteel
        ? (_pinchSize ?? s.tarteelFontSize)
        : s.quranFontSize,
    palette: pal,
    tajweed: s.tajweedColors,
    // بس «صوت مع مصحف» يبين المكتوب. «اسمع الآية» وهو يقرا ما يبدّل المصحف
    listening: widget.listenFrom != null,
    recite: _recitePage == index + _base && !(widget.tarteel && _listenMode)
        ? _recite
        : null,
    reciteFaint: _reciteFaint,
    reciteShown: widget.tarteel && !_hidden,
    tarteel: widget.tarteel,
    peek: _peek,
    hintLetter: _hintLetter,
    onWordTap: widget.tarteel ? _wordSheet : null,
    onListenFrom: widget.listenFrom != null
        ? (su, a) => unawaited(_listenFrom((su, a)))
        : null,
  );

  /// لما تشتغل تلاوة (آية، من هنا، مقطع وتكرار، أو السورة) يطلع شريط
  /// صغير تحت الصفحة بيه إيقاف مؤقت وإيقاف، حتى ما يضطر يسمع الآية لآخرها.
  /// بالترتيل وضع «استمع» إله شريطه الخاص.
  Widget _withPlayer(Widget? bar) => ValueListenableBuilder<NowPlaying?>(
    valueListenable: PlayerService.now,
    builder: (context, np, _) {
      // الشاشة كاملة: حتى شريط التشغيل يختفي، ويرجع ويا الشريط فوق بدكّة
      if (!widget.tarteel && !_chrome) {
        return const SafeArea(
          top: false,
          child: SizedBox(width: double.infinity),
        );
      }
      if (np == null || np.isLive || widget.tarteel) {
        // ولا شي تحت: نحجز مكان أزرار التلفون حتى الكتابة ما تنزل تحتها
        return bar ??
            const SafeArea(top: false, child: SizedBox(width: double.infinity));
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // قلّب الصفحة بإيده والتلاوة بصفحة ثانية: زر يرجعه لمكان القارئ
          ValueListenableBuilder<(int, int)?>(
            valueListenable: PlayerService.playingAyah,
            builder: (context, a, _) {
              if (a == null) return const SizedBox.shrink();
              final p = QuranService.pageOf(a.$1, a.$2);
              if (p == _page || _indexOf(p) == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                child: FilledButton.tonalIcon(
                  key: const ValueKey('back_to_playing'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => _goTo(p, animate: true),
                  icon: const Icon(Icons.my_location_rounded),
                  label: Text(
                    context.tr('back_to_playing', {
                      'surah': context.surahName(
                        a.$1,
                        QuranService.surah(a.$1).name,
                      ),
                      'a': context.num(a.$2),
                    }),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            top: false,
            bottom: bar == null,
            // «التفسير» صار قسم وحده بالاستماع، فما يتكرر بالشريط (أحمد ٢٥ ك١)
            // والشريط بلا اسم ولا دائرة (الاسم مكتوب فوق)
            child: const MiniPlayer(
              key: ValueKey('reader_player'),
              titleSlot: SizedBox.shrink(),
            ),
          ),
          ?bar,
        ],
      );
    },
  );

  /// الترتيل: يبدّل بين «تلاوة» (هو يقرا) و«استمع» (المقرئ يقرا)
  Future<void> _toggleMode() async {
    HapticFeedback.mediumImpact().catchError((_) {});
    if (!_listenMode) {
      await _recite?.pause();
      if (!mounted) return;
      setState(() => _listenMode = true);
      showSnack(context, context.tr('tarteel_mode_listen'));
    } else {
      await PlayerService.stop().catchError((_) {});
      if (!mounted) return;
      setState(() => _listenMode = false);
      if (_recite == null) unawaited(_startRecite(listen: false));
      showSnack(context, context.tr('tarteel_mode_recite'));
    }
  }

  /// الترتيل: يخفي الصفحة أو يظهرها، ويبقى اختياره للمرة الجاية
  void _toggleHidden() {
    final s = AppScope.read(context);
    unawaited(s.setTarteelView(hide: !_hidden));
  }

  /// «استمع ويا المصحف»: من الآية [from] لآخر المصحف بدون توقف
  Future<void> _listenFrom((int, int) from) async {
    final s = AppScope.read(context);
    try {
      await PlayerService.playRange(
        ayahReciterById(s.ayahReciter),
        from.$1,
        from.$2,
        114,
        QuranService.surah(114).ayahCount,
        speed: s.tarteelSpeed,
        saveData: s.ayahSaveData,
        resume: true,
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  /// وضع «استمع»: يشغّل الصفحة من أول آية بيها بإعدادات الاستماع
  Future<void> _playPage() async {
    final s = AppScope.read(context);
    final segs = _segmentsOf(_page);
    try {
      await PlayerService.playRange(
        ayahReciterById(s.ayahReciter),
        segs.first.surah,
        segs.first.start,
        segs.last.surah,
        segs.last.end,
        ayahRepeat: s.tarteelAyahRep,
        rangeRepeat: s.tarteelRangeRep,
        speed: s.tarteelSpeed,
        saveData: s.ayahSaveData,
        resume: true,
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  Future<void> _openPlaySheet() {
    final seg = _segmentsOf(_page).first;
    return showTarteelPlaySheet(
      context,
      page: _page,
      surah: seg.surah,
      ayah: seg.start,
    );
  }

  /// الترتيل: دكّة على كلمة حمرة تطلّع الكلمة الصحيحة وتسمّعها من القارئ
  Future<void> _wordSheet(int k) async {
    final r = _recite;
    if (r == null) return;
    if (r.listening) await r.pause();
    if (!mounted) return;
    final (surah, ayah) = r.refAt(k);
    final heard = r.erred[k];
    await showTarteelWordSheet(
      context,
      word: r.wordAt(k),
      surah: surah,
      ayah: ayah,
      heard: heard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pal = s.mushafNight ? kMushafNight : s.mushafPalette;
    final first = _firstSeg;
    final surahName = QuranService.surah(first.surah).name;
    // الشريط فوك ثابت ما يختفي (ملاحظة أحمد: شريط خفيف ثابت)
    final showBars = _chrome || _recite != null;
    return Scaffold(
      backgroundColor: pal.background,
      appBar: widget.tarteel
          ? _tarteelAppBar(context, s, first)
          : !showBars
          ? null
          : JAppBar(
              // اسم السورة كامل (يصغر إذا طويل بدل ما ينقطع)
              title: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  context.surahName(first.surah, surahName),
                  key: const Key('reader_title'),
                  maxLines: 1,
                ),
              ),
              // بس تكبير وتصغير (الخط، أو الصفحة المطبوعة)، ويا الرجوع والخروج
              actions: [
                IconButton(
                  key: const ValueKey('quran_font_bigger'),
                  tooltip: context.tr('quran_font_bigger'),
                  icon: const Icon(Icons.zoom_in_rounded, size: 28),
                  onPressed: s.quranFontSize >= 48
                      ? null
                      : () => s.setQuranFontSize(s.quranFontSize + 2),
                ),
                IconButton(
                  key: const ValueKey('quran_font_smaller'),
                  tooltip: context.tr('quran_font_smaller'),
                  icon: const Icon(Icons.zoom_out_rounded, size: 28),
                  onPressed: s.quranFontSize <= 20
                      ? null
                      : () => s.setQuranFontSize(s.quranFontSize - 2),
                ),
              ],
              // شريط واحد رفيع: هدف القراءة صار بملخّص اليوم بالرئيسية بس
              // (أحمد: الأشرطة ماخذة الشاشة). وبالعرضي أوطى بعد
              toolbarHeight:
                  MediaQuery.of(context).orientation == Orientation.landscape
                  ? 44
                  : 52,
            ),
      body: Listener(
        onPointerDown: widget.tarteel ? _pinchDown : null,
        onPointerMove: widget.tarteel ? _pinchMove : null,
        onPointerUp: widget.tarteel ? _pinchUp : null,
        onPointerCancel: widget.tarteel ? _pinchUp : null,
        child: GestureDetector(
          // دكّة على مكان فاضي: تطلع الأزرار أو تخفيها (الدكّة على آية تفتح الآية)
          behavior: HitTestBehavior.translucent,
          onTap: _onScreenTap,
          child: SafeArea(
            top: !showBars,
            bottom: false,
            // العرضي: أزرار التلفون على الجنب ما تغطّي الصفحة
            left: true,
            right: true,
            child: Directionality(
              // المصحف دائماً من اليمين لليسار حتى لو الواجهة إنكليزية
              textDirection: TextDirection.rtl,
              child: Stack(
                children: [
                  Positioned.fill(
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
                                key: _itemKeys.putIfAbsent(
                                  index,
                                  GlobalKey.new,
                                ),
                                child: _page_(s, pal, index, scroll: true),
                              ),
                            ),
                          )
                        : PageView.builder(
                            controller: _controller,
                            itemCount: _count,
                            onPageChanged: _onPageChanged,
                            itemBuilder: (context, index) =>
                                _page_(s, pal, index),
                          ),
                  ),
                  if (_showStopChip(s))
                    Positioned(
                      top: 10,
                      left: 0,
                      right: 0,
                      child: Center(child: _stopChip(s)),
                    ),
                  // تذكير سجود التلاوة (اختياري، مطفي): صفحة بيها سجدة
                  if (s.sajdahReminder && _pageHasSajdah(_page))
                    Positioned(
                      bottom: 10,
                      left: 0,
                      right: 0,
                      child: Center(child: _sajdahChip()),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _withPlayer(
        widget.tarteel
            ? (_listenMode
                  ? TarteelListenBar(
                      pageColor: pal.page,
                      textColor: pal.text,
                      onPlay: _playPage,
                      onSettings: _openPlaySheet,
                      onMode: _toggleMode,
                    )
                  : _recite == null
                  ? null
                  : TarteelBar(
                      session: _recite!,
                      pageColor: pal.page,
                      textColor: pal.text,
                      hidden: _hidden,
                      hintLetter: _hintLetter,
                      onHide: _toggleHidden,
                      onMode: _toggleMode,
                      onHintLetter: () =>
                          setState(() => _hintLetter = !_hintLetter),
                      onPeek: (v) => setState(() => _peek = v),
                      onAgain: _startRecite,
                      onEngine: _changeEngine,
                      bookmarked: s.isBookmarked(_page),
                      onBookmark: _toggleBookmark,
                      onSettings: _viewSettings,
                      onHearMe: _lastTape == null ? null : _toggleTape,
                      hearMePlaying: _tapePlaying,
                      onMistakes: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TarteelMistakesScreen(
                            current: {
                              for (final e in _recite!.mistakeLog.entries)
                                e.key: List.of(e.value),
                            },
                          ),
                        ),
                      ),
                      onNext: _page < _base + _count - 1
                          ? () => _goTo(_page + 1, animate: true)
                          : null,
                    ))
            : _recite != null
            ? _RecitePanel(
                session: _recite!,
                faint: _reciteFaint,
                onFaint: () => setState(() => _reciteFaint = !_reciteFaint),
                onClose: _endRecite,
                onAgain: _startRecite,
                onNext: _page < _base + _count - 1
                    ? () {
                        _endRecite();
                        _goTo(_page + 1, animate: true);
                      }
                    : null,
                color: s.mushafNight ? pal.banner : AppColors.primary,
                onEngine: _changeEngine,
              )
            : null,
      ),
    );
  }
}

/// إعدادات العرض: حجم الخط، الوضع الليلي، لون الصفحة، الشاشة شغالة، الترجمة
class MushafViewSettings extends StatelessWidget {
  const MushafViewSettings({
    super.key,
    required this.onScroll,
    this.onSurahAlone,
  });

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
            SwitchListTile(
              key: const ValueKey('reader_tajweed_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('tajweed_colors')),
              subtitle: Text(context.tr('tajweed_colors_hint')),
              secondary: const Icon(Icons.palette_outlined),
              value: s.tajweedColors,
              onChanged: s.setTajweedColors,
            ),
            if (s.tajweedColors)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SegmentedButton<bool>(
                  key: const ValueKey('reader_tajweed_tone'),
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: Text(context.tr('tajweed_calm')),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text(context.tr('tajweed_vivid')),
                    ),
                  ],
                  selected: {s.tajweedCalm},
                  onSelectionChanged: (v) => s.setTajweedCalm(v.first),
                  showSelectedIcon: false,
                ),
              ),
            SwitchListTile(
              key: const ValueKey('reader_sajdah_switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('sajdah_reminder')),
              subtitle: Text(context.tr('sajdah_reminder_hint')),
              secondary: const Icon(Icons.mosque_outlined),
              value: s.sajdahReminder,
              onChanged: s.setSajdahReminder,
            ),
            // «طباعة كبيرة» انشالت (أحمد 24/12): التكبير والتصغير فوك يكفي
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
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ListenSectionScreen(mode: 'tajweed'),
                  ),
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
            if (s.mushafColor != kDefaultMushafColor)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('mushaf_color_reset'),
                  onPressed: () => s.setMushafColor(kDefaultMushafColor),
                  icon: const Icon(Icons.restart_alt),
                  label: Text(context.tr('color_reset')),
                ),
              ),
            const SizedBox(height: 6),
            Text(
              context.tr('longpress_verse_hint'),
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
    this.listening = false,
    this.onlySurah,
    this.onNextSurah,
    this.scroll = false,
    this.recite,
    this.reciteFaint = false,
    this.reciteShown = false,
    this.tarteel = false,
    this.peek = false,
    this.hintLetter = false,
    this.onWordTap,
    this.onListenFrom,
  });
  final int page;

  /// «تلاوة مع المصحف»: دكّة على أي آية والقارئ يقرا منها
  /// (أحمد ٢٥ ك١: «من اروح على اي اية يقراها مو يبدي من البداية»)
  final void Function(int surah, int ayah)? onListenFrom;

  /// قسم الترتيل: الآية الحالية خضرة، والغلط أحمر وينضغط
  final bool tarteel;

  /// كبسة مطوّلة: تبيّن كل الكلمات المخفية باهتة لحظة
  final bool peek;

  /// تلميح: أول حرف من كل كلمة مخفية يبين
  final bool hintLetter;
  final void Function(int word)? onWordTap;

  /// التسميع شغال على هاي الصفحة: الكلمات مخفية وتطلع وهو يقرأ
  final ReciteSession? recite;
  final bool reciteFaint;

  /// الترتيل بوضع المتابعة: الصفحة كلها ظاهرة، واللي يقراه يخضرّ
  final bool reciteShown;

  /// بوضع التمرير: الصفحة بطولها الكامل وبلا تمرير داخلي
  final bool scroll;

  /// إذا مو null: نعرض قطعة هاي السورة بس من الصفحة
  final int? onlySurah;
  final VoidCallback? onNextSurah;
  final double fontSize;
  final MushafPalette palette;
  final bool tajweed;

  /// يسمع ويا المصحف: دائماً المصحف المكتوب (الخط يكبر، والآية تتلوّن)،
  /// مو صورة الصفحة المطبوعة
  final bool listening;
  @override
  State<_MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<_MushafPage> {
  final List<GestureRecognizer> _recognizers = [];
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
        listening: widget.listening,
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
    if (!s.quranTapNumberStop) return;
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
  Widget build(BuildContext context) {
    final r = widget.recite;
    if (r != null) {
      return ListenableBuilder(
        listenable: r,
        builder: (context, _) => _buildPage(context, null),
      );
    }
    return ValueListenableBuilder<(int, int)?>(
      valueListenable: PlayerService.playingAyah,
      builder: (context, playing, _) => _buildPage(context, playing),
    );
  }

  /// لون كلمة بالتسميع: الظاهرة بلون الصفحة، المخفية شفافة (أو باهتة)
  static const Color tarteelGreen = Color(0xFF1E9E63);
  static const Color tarteelRed = Color(0xFFD93A3A);
  static const Color tarteelGold = Color(0xFFB7791F);

  TextStyle _reciteStyle(ReciteSession r, int k, MushafPalette pal) {
    if (k < r.pos) {
      if (widget.tarteel) {
        if (r.erred.containsKey(k) || r.helped.contains(k)) {
          return const TextStyle(color: tarteelRed);
        }
        // «راجع هاي الكلمة»: ذهبي بخلفية خفيفة، مو غلط
        if (r.review.contains(k)) {
          return TextStyle(
            color: tarteelGold,
            backgroundColor: tarteelGold.withValues(alpha: 0.16),
          );
        }
        // آخر كلمة انكتبت هسه: خلفية خضرة خفيفة حتى يعرف وين وصل
        if (r.listening && k == r.pos - 1) {
          return TextStyle(
            color: tarteelGreen,
            backgroundColor: tarteelGreen.withValues(alpha: 0.14),
          );
        }
        if (r.isCurrentAyah(k)) return const TextStyle(color: tarteelGreen);
        return TextStyle(color: pal.text);
      }
      return TextStyle(
        color: r.helped.contains(k) ? AppColors.accent : pal.text,
      );
    }
    final hidden = widget.reciteShown
        ? pal.text
        : widget.peek
        ? pal.text.withValues(alpha: 0.45)
        : widget.reciteFaint
        ? pal.text.withValues(alpha: 0.13)
        : Colors.transparent;
    // الترتيل والصفحة مخفية: ورقة بيضة بيها أرقام الآيات بس، مثل الفيديو
    if (r.wrongAt == k) {
      // مكان الكلمة اللي لازم تنعاد: ينعلّم بلون بدون ما تنكشف
      return TextStyle(
        color: hidden,
        backgroundColor: const Color(0xFFE53935).withValues(alpha: 0.28),
      );
    }
    return TextStyle(color: hidden);
  }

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
    final r = widget.recite;
    var k = 0; // رقم الكلمة بالصفحة (للتسميع)
    for (var ci = 0; ci < segments.length; ci++) {
      final seg = segments[ci];
      // بالتسميع: البسملة تطلع لما يقرأها أو يبدي بالسورة
      final basmalaShown =
          r == null ||
          widget.tarteel ||
          (r.basmala[ci] ?? 0) > 0 ||
          r.pos > k ||
          (r.pos == k && r.done);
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
                  fontFamilyFallback: AppTheme.quranFallback,
                  fontSize: widget.fontSize,
                  color: basmalaShown
                      ? pal.text
                      : widget.reciteFaint
                      ? pal.text.withValues(alpha: 0.13)
                      : Colors.transparent,
                ),
              ),
            ),
          );
        }
      }
      final spans = <InlineSpan>[];
      for (var a = seg.start; a <= seg.end; a++) {
        // ضغطة مطوّلة على الآية تطلع مساعداتها (الضغطة العادية للقراءة بس)
        final jump = widget.onListenFrom;
        final GestureRecognizer tap = jump != null
            ? (TapOrLongPress()
                ..onShortTap = (() => jump(seg.surah, a))
                ..onLongPress = () => _verseActions(seg.surah, a))
            : (LongPressGestureRecognizer()
                ..onLongPress = () => _verseActions(seg.surah, a));
        _recognizers.add(tap);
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
        if (r != null) {
          // التسميع: كل كلمة لوحدها بمكانها، تطلع بس لما تنقرى صح
          final words = hifzWords(
            QuranService.display(seg.surah, a, stripBasmala: true),
          );
          for (var w = 0; w < words.length; w++) {
            final text = AppTheme.qt(w == 0 ? words[w] : ' ${words[w]}');
            final style = _reciteStyle(r, k, pal);
            final wordNo = k;
            TapGestureRecognizer? tapWord;
            if (widget.onWordTap != null &&
                k < r.pos &&
                (r.erred.containsKey(k) ||
                    r.helped.contains(k) ||
                    r.review.contains(k))) {
              tapWord = TapGestureRecognizer()
                ..onTap = () => widget.onWordTap!(wordNo);
              _recognizers.add(tapWord);
            }
            final hint =
                widget.hintLetter &&
                    k >= r.pos &&
                    !widget.peek &&
                    !widget.reciteShown
                ? firstLetterSplit(text)
                : null;
            if (hint != null) {
              // أول حرف يبين باهت، وباقي الكلمة مخفية بنفس مكانها
              spans.add(
                TextSpan(
                  text: hint.$1,
                  style: style.copyWith(
                    color: pal.text.withValues(alpha: 0.55),
                  ),
                ),
              );
              spans.add(TextSpan(text: hint.$2, style: style));
            } else {
              spans.add(
                TextSpan(text: text, style: style, recognizer: tapWord),
              );
            }
            k++;
          }
        } else if (tj != null && a - 1 < tj.length) {
          var pieces = Tajweed.parse(tj[a - 1]);
          if (a == 1 && seg.surah != 1 && Tajweed.startsWithBasmala(pieces)) {
            pieces = Tajweed.stripBasmala(pieces);
          }
          // خط مصحف المدينة: الألوان على نص المجمع نفسه (بدون دائرة منقطة)
          pieces = Tajweed.forDisplay(pieces, seg.surah, a);
          // حماية أخيرة: إذا بقت علامة منفصلة (دائرة منقطة)، الآية تنعرض
          // بلون واحد بدل ما تطلع مكسورة
          if (Tajweed.hasOrphanMark(pieces)) {
            pieces = [TajweedPiece(Tajweed.plain(pieces), null)];
          }
          // الحرف الملوّن: شرح حكمه من «شرح الأحكام» بالضغطة المطوّلة
          for (final p in pieces) {
            spans.add(
              TextSpan(
                text: AppTheme.qt(p.text),
                recognizer: tap,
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
              text: AppTheme.qt(
                QuranService.display(seg.surah, a, stripBasmala: true),
              ),
              recognizer: tap,
              style: bg == null ? null : TextStyle(backgroundColor: bg),
            ),
          );
        }
        final stopHere = s.isStopMark(seg.surah, a);
        if (s.ayahMarker == 'classic') {
          // رقم الآية: دكّة تحط علامة التوقف بس إذا مختارها بالإعدادات،
          // وإلا مثل الآية: ضغطة مطوّلة للمساعدات
          final GestureRecognizer nr = s.quranTapNumberStop
              ? (TapGestureRecognizer()..onTap = () => _numberTap(seg.surah, a))
              : tap;
          if (s.quranTapNumberStop) _recognizers.add(nr);
          spans.add(
            TextSpan(
              text: ' ﴿${Arabic.digits(a)}﴾ ',
              style: TextStyle(color: pal.frame, fontWeight: FontWeight.w700),
              recognizer: r == null ? nr : null,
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
          final mSize = widget.fontSize * 1.25;
          final oval = s.ayahMarker == 'bronze';
          spans.add(
            SizedWidgetSpan(
              size: Size(
                (oval ? mSize * 0.92 : mSize) + widget.fontSize * 0.24,
                oval ? mSize * 1.12 : mSize,
              ),
              child: GestureDetector(
                onTap: r != null || !s.quranTapNumberStop
                    ? null
                    : () => _numberTap(seg.surah, a),
                onLongPress: r != null
                    ? null
                    : () => _verseActions(seg.surah, a),
                child: Semantics(
                  label: stopHere
                      ? context.tr('stop_mark')
                      : context.tr('ayah_n', {'n': Arabic.digits(a)}),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.fontSize * 0.12,
                    ),
                    child: AyahMarker(
                      number: a,
                      size: mSize,
                      color: markerColor,
                      pageColor: pal.page,
                      stop: stopHere,
                      oval: oval,
                    ),
                  ),
                ),
              ),
            ),
          );
          // أحمد ٣١ ك١ (الأعراف ٤٦ و٨٢): «اكو دائما فراغات بين الاسطر». السبب:
          // الآية اللي بعد الرقم تبدي بلا مسافة، فآخر كلمة + الرقم + أول كلمة
          // من الآية الجاية يصيرن كتلة وحدة ما تنكسر، وإذا ما وسعت بالسطر تنزل
          // كلها، والسطر المضبوط (justify) يوزّع الفراغ الكبير على مسافات قليلة.
          // هسه مسافة بعد الرقم بس: الرقم يبقى لاصق بآيته (ما يبدي بيه سطر)،
          // والسطر يقدر ينكسر بعده. النص نفسه ما تغيّر.
          spans.add(const TextSpan(text: ' '));
        }
        // علامة التوقف بالشكل الكلاسيكي: شارة صغيرة بعد رقم الآية
        if (stopHere && s.ayahMarker == 'classic') {
          spans.add(
            SizedWidgetSpan(
              size: Size(widget.fontSize * 0.7 + 12, widget.fontSize * 0.7 + 8),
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
        BalancedParagraph(
          spans: spans,
          style: TextStyle(
            fontFamily: AppTheme.quranFont,
            fontFamilyFallback: AppTheme.quranFallback,
            fontSize: widget.fontSize,
            height: 2.1,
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
        // رقم الصفحة والجزء على الصفحة نفسها، مثل المصحف الورقي.
        // بالترتيل سطر الشرح بالشريط الجوّه بس (أحمد: لا سطرين بنفس الحچي)
        if (r == null)
          Text(
            '${context.tr('page_n', {'n': context.num(widget.page)})} • ${context.tr('juz_n', {'n': context.num(QuranService.juzOfPage(widget.page))})}',
            key: const Key('page_juz_footer'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: pal.text.withValues(alpha: 0.6),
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
    // العرضي: الصفحة كلها (ويا إطارها) تنسحب لفوق ولتحت، مو الإطار ثابت
    // والكتابة تنقطع بيه
    if (MediaQuery.of(context).orientation == Orientation.landscape) {
      return SingleChildScrollView(
        key: const ValueKey('landscape_page_scroll'),
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          decoration: deco,
          child: body,
        ),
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

/// شريط التسميع تحت الصفحة: الرسالة، الميكروفون، مساعدة، تلميح، إنهاء
class _RecitePanel extends StatelessWidget {
  const _RecitePanel({
    required this.session,
    required this.faint,
    required this.onFaint,
    required this.onClose,
    required this.onAgain,
    required this.onNext,
    required this.color,
    required this.onEngine,
  });
  final ReciteSession session;
  final VoidCallback onEngine;
  final bool faint;
  final VoidCallback onFaint;
  final VoidCallback onClose;
  final VoidCallback onAgain;
  final VoidCallback? onNext;
  final Color color;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final r = session;
      final msg = r.msg;
      final textStyle = TextStyle(color: AppColors.white, fontSize: 15);
      return Container(
        key: const Key('recite_panel'),
        color: color,
        padding: EdgeInsets.fromLTRB(
          12,
          8,
          12,
          8 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              msg == null ? context.tr('recite_hint') : context.tr(msg),
              key: const Key('recite_msg'),
              textAlign: TextAlign.center,
              style: textStyle.copyWith(
                color: r.msgWarn ? const Color(0xFFFFCDD2) : AppColors.white,
                fontWeight: r.msgWarn ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (!r.done && r.wrongAt != null && r.heardWrong != null)
              Builder(
                builder: (context) {
                  final (ci, ayah) = r.ayahAt(r.wrongAt!);
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      context.tr('recite_heard', {
                        'w': r.heardWrong!,
                        'ref':
                            '${context.num(r.chunks[ci].surah)}:${context.num(ayah)}',
                      }),
                      key: const Key('recite_heard'),
                      textAlign: TextAlign.center,
                      style: textStyle.copyWith(
                        color: const Color(0xFFFFCDD2),
                        fontSize: 14,
                      ),
                    ),
                  );
                },
              ),
            if (r.done) ...[
              const SizedBox(height: 4),
              Text(
                context.tr('recite_mistakes', {'n': context.num(r.mistakes)}),
                textAlign: TextAlign.center,
                style: textStyle.copyWith(color: const Color(0xFFFCEBC4)),
              ),
              Builder(
                builder: (context) {
                  final s = AppScope.of(context);
                  final now = DateTime.now();
                  return Text(
                    context.tr('recite_today', {
                      'n': context.num(s.recitePagesOn(now)),
                      'd': context.num(s.reciteStreak(now)),
                    }),
                    key: const Key('recite_today'),
                    textAlign: TextAlign.center,
                    style: textStyle.copyWith(
                      color: const Color(0xFFFCEBC4),
                      fontSize: 14,
                    ),
                  );
                },
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('recite_again'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.white,
                        side: BorderSide(color: AppColors.white),
                      ),
                      icon: const Icon(Icons.replay),
                      label: Text(context.tr('recite_again')),
                      onPressed: onAgain,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: onNext == null
                        ? OutlinedButton.icon(
                            key: const Key('recite_close'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.white,
                              side: BorderSide(color: AppColors.white),
                            ),
                            icon: const Icon(Icons.close),
                            label: Text(context.tr('recite_close')),
                            onPressed: onClose,
                          )
                        : FilledButton.icon(
                            key: const Key('recite_next'),
                            icon: const Icon(Icons.arrow_back),
                            label: Text(context.tr('recite_next')),
                            onPressed: onNext,
                          ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.spaceEvenly,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  IconButton(
                    key: const Key('recite_close'),
                    tooltip: context.tr('recite_close'),
                    icon: Icon(Icons.close, color: AppColors.white),
                    onPressed: onClose,
                  ),
                  IconButton(
                    key: const Key('recite_faint'),
                    tooltip: context.tr('recite_faint'),
                    icon: Icon(
                      faint ? Icons.visibility : Icons.visibility_off_outlined,
                      color: AppColors.white,
                    ),
                    onPressed: onFaint,
                  ),
                  if (r.silent) ...[
                    OutlinedButton(
                      key: const Key('recite_word'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.white,
                        side: BorderSide(color: AppColors.white),
                      ),
                      onPressed: r.reveal,
                      child: Text(context.tr('hifz_next_word')),
                    ),
                    OutlinedButton(
                      key: const Key('recite_ayah'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.white,
                        side: BorderSide(color: AppColors.white),
                      ),
                      onPressed: () => r.reveal(toAyahEnd: true),
                      child: Text(context.tr('hifz_show_ayah')),
                    ),
                  ] else
                    // زر الميكروفون الكبير، يضوي وهو يسمع
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: r.listening
                            ? [
                                BoxShadow(
                                  color: const Color(
                                    0xFF66BB6A,
                                  ).withValues(alpha: 0.7),
                                  blurRadius: 18,
                                  spreadRadius: 4,
                                ),
                              ]
                            : const [],
                      ),
                      child: FloatingActionButton(
                        key: const Key('recite_mic'),
                        heroTag: 'recite_mic',
                        backgroundColor: r.listening
                            ? const Color(0xFF43A047)
                            : AppColors.accent,
                        tooltip: context.tr(
                          r.listening ? 'hifz_mic_stop' : 'hifz_mic_start',
                        ),
                        onPressed: r.listening ? r.pause : r.start,
                        child: Icon(
                          r.listening ? Icons.mic : Icons.mic_none,
                          color: AppColors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  if (!r.silent)
                    IconButton(
                      key: const Key('recite_help'),
                      tooltip: context.tr('hifz_next_word'),
                      icon: Icon(
                        Icons.lightbulb_outline,
                        color: AppColors.white,
                      ),
                      onPressed: r.help,
                    ),
                  IconButton(
                    key: const Key('recite_silent'),
                    tooltip: context.tr(
                      r.silent ? 'recite_voice' : 'recite_silent',
                    ),
                    icon: Icon(
                      r.silent ? Icons.mic_none : Icons.hearing_disabled,
                      color: AppColors.white,
                    ),
                    onPressed: () => r.setSilent(!r.silent),
                  ),
                  Text(
                    '${context.num(r.pos)}/${context.num(r.total)}',
                    style: textStyle,
                  ),
                ],
              ),
              // طريقة السماع: خدمة الموبايل أو ترتيل بدون نت (تتغير من هنا)
              TextButton.icon(
                key: const Key('recite_engine'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFFCEBC4),
                  visualDensity: VisualDensity.compact,
                ),
                icon: Icon(
                  r.offline
                      ? Icons.offline_bolt_outlined
                      : Icons.cloud_outlined,
                  size: 18,
                ),
                label: Text(
                  context.tr(
                    r.offline
                        ? 'recite_engine_offline'
                        : 'recite_engine_google',
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
                onPressed: onEngine,
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// للفحص بس: مصدر صوت بديل عن نموذج ترتيل الحقيقي
@visibleForTesting
class QuranReaderScreenDebug {
  QuranReaderScreenDebug._();
  static ReciteVoice Function(String path)? voice;

  /// للفحص: بدل فحص ملفات التجويد (null = الفحص الحقيقي)
  static bool? trackReady;
}

/// دكّة قصيرة وضغطة مطوّلة على نفس الآية: القصيرة شي، والمطوّلة شي ثاني
/// (الدكّة تنحسب بس إذا الإصبع رفع قبل وقت الضغطة المطوّلة وبدون سحب)
class TapOrLongPress extends LongPressGestureRecognizer {
  VoidCallback? onShortTap;
  bool _long = false;

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerDownEvent) _long = false;
    if (event is PointerUpEvent &&
        !_long &&
        state == GestureRecognizerState.possible) {
      onShortTap?.call();
    }
    super.handlePrimaryPointer(event);
  }

  @override
  void didExceedDeadline() {
    _long = true;
    super.didExceedDeadline();
  }
}
