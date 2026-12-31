import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/ayah_audio_store.dart';
import '../../services/media_api.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/sleep_timer_card.dart';
import '../../widgets/common.dart';
import '../../widgets/icon_tile.dart';
import '../quran/quran_reader_screen.dart';
import '../tarteel/tarteel_recordings_screen.dart';
import 'live_screen.dart';
import '../settings_screen.dart' show SectionSettingsScreen;
import 'reciter_screen.dart';
import 'tajweed_section.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/surah_search_picker.dart';

/// تبويب الاستماع: خمس أقسام بس، كل قسم يفتح شاشته وحده وبيه كل شغله
/// (أحمد ٢٥ ك١: «خمس اقسام استماع افوت مثلا على صوت مع تلاوه... بي شغل لوحده»)
class ListenScreen extends StatelessWidget {
  const ListenScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    // من تنفتح من مكان ثاني (مو من الشريط السفلي): شريط التشغيل هنا
    bottomNavigationBar: ModalRoute.of(context)?.canPop ?? false
        ? const PlayerBar()
        : null,
    appBar: JAppBar(title: Text(context.tr('listen_title'))),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        ListenSections(
          onSelect: (v) => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ListenSectionScreen(mode: v)),
          ),
        ),
      ],
    ),
  );
}

/// شاشة قسم واحد من الاستماع، وبيها كل شي يخصه وبس
class ListenSectionScreen extends StatefulWidget {
  const ListenSectionScreen({super.key, required this.mode});

  /// 'mushaf' صوت مع مصحف، 'tafsir' التفسير، 'audio' صوت فقط،
  /// 'live' البث المباشر، 'radio' الإذاعات، 'tajweed' أحكام التجويد
  final String mode;
  @override
  State<ListenSectionScreen> createState() => _ListenSectionScreenState();
}

class _ListenSectionScreenState extends State<ListenSectionScreen> {
  late Future<List<Reciter>> _future;
  String _query = '';
  RecitationType? _type;

  @override
  void initState() {
    super.initState();
    // القسم يتذكّر وحده (الاختيار يمشي على «اختار سورة» بالمصحف وهكذا)
    _future = widget.mode == 'audio'
        ? MediaApi.reciters()
        : Future.value(const <Reciter>[]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).setListenMode(widget.mode);
    });
  }

  void _reload() => setState(() {
    _future = MediaApi.reciters(refresh: true);
  });

  String get _titleKey =>
      ListenSections.all.firstWhere((e) => e.$1 == widget.mode).$3;

  Widget _list(List<Widget> children) =>
      ListView(padding: const EdgeInsets.only(bottom: 24), children: children);

  void _open(Reciter r) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => ReciterScreen(reciter: r)));

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final mode = widget.mode;
    final Widget? simple = switch (mode) {
      'live' => _list(const [LivePanel(part: 'tv')]),
      'radio' => _list(const [LivePanel(part: 'radio')]),
      'tajweed' => const TajweedSection(),
      'tafsir' => _list([
        const MushafListenCard(reciters: [], mode: 'tafsir'),
        const TafsirVoicePicker(),
        SectionTitle(
          context.tr('listen_tafsir_title'),
          icon: Icons.record_voice_over_rounded,
        ),
        for (var n = 1; n <= 114; n++) TafsirSurahTile(surah: n),
        const SourceNote(textKey: 'source_mp3quran'),
      ]),
      'mushaf' => _list([
        const MushafListenCard(reciters: [], mode: 'mushaf'),
        // قرّاء «مع المصحف» وحدهم (آية آية)، وكل قارئ ينزّل وحده
        // للتلفون (أحمد ٢٥ ك١: «تنزيل قرأ القرآن اني انزلها وحدها»)
        SectionTitle(
          context.tr('listen_mushaf_reciters'),
          icon: Icons.menu_book_rounded,
        ),
        ValueListenableBuilder<int>(
          valueListenable: AyahAudioStore.changed,
          builder: (context, _, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                const AyahDownloadProgress(),
                for (final r in kAyahReciters) AyahReciterCard(reciter: r),
              ],
            ),
          ),
        ),
      ]),
      _ => null,
    };
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr(_titleKey)),
        actions: [
          if (mode == 'mushaf')
            SectionSettingsScreen.button(
              context,
              'listen_mushaf',
              sectionKey: _titleKey,
            ),
          if (mode == 'audio')
            SectionSettingsScreen.button(
              context,
              'listen_audio',
              sectionKey: _titleKey,
            ),
        ],
      ),
      body:
          simple ??
          FutureBuilder<List<Reciter>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError || (snap.data?.isEmpty ?? true)) {
                return NetErrorView(onRetry: _reload);
              }
              final all = snap.data!;
              final filtered = MediaApi.search(
                all,
                _query,
              ).where((r) => _type == null || r.hasType(_type!)).toList();
              final searching = _query.isNotEmpty || _type != null;
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (!searching) ...[
                      MushafListenCard(reciters: all, mode: 'audio'),
                      const SleepTimerCard(),
                    ],
                    ..._reciterList(context, s, all, filtered, searching),
                  ],
                ),
              );
            },
          ),
    );
  }

  List<Widget> _reciterList(
    BuildContext context,
    SettingsService s,
    List<Reciter> all,
    List<Reciter> filtered,
    bool searching,
  ) => [
    if (s.reciterId != null && !searching) ...[
      SectionTitle(context.tr('my_reciter'), icon: Icons.favorite),
      for (final r in all.where((r) => r.id == s.reciterId))
        ReciterTile(reciter: r, onTap: () => _open(r)),
    ],
    Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: TextField(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: context.tr('search_reciter'),
          // أصغر تلفون (320): التلميح الطويل ينزل لسطر ثاني بدل ما ينقص
          hintMaxLines: 2,
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: AppColors.accentSoft),
          ),
        ),
        onChanged: (v) => setState(() => _query = v),
      ),
    ),
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (final t in [
            null,
            RecitationType.murattal,
            RecitationType.mujawwad,
            RecitationType.muallim,
          ])
            Padding(
              padding: const EdgeInsets.all(4),
              child: ChoiceChip(
                label: Text(context.tr(_typeKey(t))),
                selected: _type == t,
                selectedColor: AppColors.accent,
                onSelected: (_) => setState(() => _type = t),
              ),
            ),
        ],
      ),
    ),
    if (!searching) ...[
      SectionTitle(context.tr('reciters_featured'), icon: Icons.star),
      for (final r in MediaApi.featured(all))
        ReciterTile(reciter: r, onTap: () => _open(r)),
      SectionTitle(context.tr('reciters_iraq'), icon: Icons.place),
      for (final r in MediaApi.iraqi(all))
        ReciterTile(reciter: r, onTap: () => _open(r)),
      SectionTitle(
        context.tr('reciters_all', {'n': all.length}),
        icon: Icons.library_music,
      ),
    ],
    for (final r in filtered) ReciterTile(reciter: r, onTap: () => _open(r)),
    if (filtered.isEmpty)
      Padding(
        padding: const EdgeInsets.all(30),
        child: Text(context.tr('no_results'), textAlign: TextAlign.center),
      ),
    const SourceNote(textKey: 'source_mp3quran'),
  ];

  static String _typeKey(RecitationType? t) => switch (t) {
    null => 'type_all',
    RecitationType.murattal => 'type_murattal',
    RecitationType.mujawwad => 'type_mujawwad',
    RecitationType.muallim => 'type_muallim',
    RecitationType.other => 'type_all',
  };
}

/// سطر قارئ: صورة بأول حرف من اسمه، واسمه، وأنواع تلاواته
class ReciterTile extends StatelessWidget {
  const ReciterTile({super.key, required this.reciter, required this.onTap});
  final Reciter reciter;
  final VoidCallback onTap;

  static final _colors = [
    AppColors.primaryMid,
    AppColors.accent,
    AppColors.pink,
    AppColors.primary,
  ];

  @override
  Widget build(BuildContext context) {
    final color = _colors[reciter.id % _colors.length];
    final types = <String>[
      if (reciter.hasType(RecitationType.murattal)) context.tr('type_murattal'),
      if (reciter.hasType(RecitationType.mujawwad)) context.tr('type_mujawwad'),
      if (reciter.hasType(RecitationType.muallim)) context.tr('type_muallim'),
    ];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: color.withValues(alpha: 0.25),
          child: Text(
            reciter.name.characters.first,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: color == AppColors.accent ? AppColors.primary : color,
            ),
          ),
        ),
        title: Text(
          reciter.name,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            if (reciter.isIraqi) context.tr('country_iraq'),
            ...types,
          ].join(' • '),
          style: TextStyle(fontSize: 14, color: AppColors.textSoft),
        ),
        trailing: const GoChevron(),
      ),
    );
  }
}

/// «استمع ويا المصحف» و«كمل من وين وقفت»: نفس المشغّل، والمصحف يتابع الصوت
class MushafListenCard extends StatefulWidget {
  const MushafListenCard({super.key, required this.reciters, this.mode});
  final List<Reciter> reciters;

  /// القسم اللي هي بيه (null = آخر قسم انختار)
  final String? mode;

  @override
  State<MushafListenCard> createState() => MushafListenCardState();
}

class MushafListenCardState extends State<MushafListenCard> {
  Map<String, dynamic>? _last;

  @override
  void initState() {
    super.initState();
    _reload();
    // «كمّل الاستماع» يتحدث وحده لما يسمع آية جديدة أو يوكّف
    PlayerService.playingAyah.addListener(_reload);
    PlayerService.now.addListener(_reload);
  }

  @override
  void dispose() {
    PlayerService.playingAyah.removeListener(_reload);
    PlayerService.now.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    final mode = widget.mode ?? 'mushaf';
    PlayerService.lastSession(
      type: mode == 'audio'
          ? 'surah'
          : mode == 'tafsir'
          ? 'tafsir'
          : 'ayah',
    ).then((m) {
      if (mounted) setState(() => _last = m);
    });
  }

  void _openMushaf((int, int) from) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuranReaderScreen(
          initialPage: QuranService.pageOf(from.$1, from.$2),
          listenFrom: from,
        ),
      ),
    );
  }

  /// من وين يبدي: من أول السورة، لو من الآية اللي وقف عليها
  Future<int?> _askWhere(int n, int at) => showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ctx.surahName(n, QuranService.surah(n).name),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const ValueKey('listen_from_stop'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                ctx.tr('listen_from_ayah', {'a': ctx.num(at)}),
                style: const TextStyle(fontSize: 17),
              ),
              onPressed: () => Navigator.pop(ctx, at),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey('listen_from_start'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 54)),
              icon: const Icon(Icons.replay_rounded),
              label: Text(
                ctx.tr('listen_surah_start'),
                style: const TextStyle(fontSize: 17),
              ),
              onPressed: () => Navigator.pop(ctx, 1),
            ),
            const SizedBox(height: 10),
            Text(
              ctx.tr('listen_tap_ayah_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    ),
  );

  /// يختار سورة بالبحث، وتشتغل حسب الزر: ويا المصحف (الصفحة تقلب) أو صوت بس
  Future<void> _pickSurah() async {
    final n = await showSurahSearchPicker(context);
    if (n == null || !mounted) return;
    await _play(n);
  }

  /// يشغّل السورة n حسب الاختيار تحت
  Future<void> _play(int n) async {
    final m = _last;
    final mode = _mode;
    if (mode == 'tafsir') {
      await TafsirSurahTile.play(context, n);
      return;
    }
    if (mode == 'mushaf') {
      // نفس السورة اللي وقف بيها: يكمل من الآية اللي وقف عليها، مو من الأول
      // (أحمد ٢٥ ك١: «تأكد ان الصوت يبدأ من الايه لي وقفت عليها»)
      final at = ListenResume.ayahFor(m, n);
      if (at <= 1) {
        _openMushaf((n, 1));
        return;
      }
      // وقف بنص هاي السورة: هو يختار من أولها لو من وين وقف
      // (أحمد ٢٥ ك١: «اذا اريد من البداية او من اي مكان يقرأ»)
      final from = await _askWhere(n, at);
      if (from != null && mounted) _openMushaf((n, from));
      return;
    }
    // صوت بس، نفس السورة ونفس القارئ: يكمل من نفس الثانية
    if (m != null && m['type'] == 'surah' && m['s'] == n) {
      await _resume(m);
      return;
    }
    await _playAudio(n, m);
  }

  /// صوت بس: آخر قارئ سمعه، وإذا ما اكو أول قارئ بالقائمة
  Future<void> _playAudio(int n, Map<String, dynamic>? m) async {
    final r =
        widget.reciters.where((x) => x.id == m?['reciter']).firstOrNull ??
        widget.reciters.firstOrNull;
    if (r == null) return;
    final mo =
        r.moshafs.where((x) => x.id == m?['moshaf']).firstOrNull ??
        r.defaultMoshaf;
    try {
      await PlayerService.playSurah(r, mo, n);
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  /// يكمل من وين وقف: ويا المصحف آية آية، أو السورة من نفس الثانية
  String get _mode => widget.mode ?? AppScope.read(context).listenMode;

  Future<void> _resume(Map<String, dynamic> m) async {
    final s = (m['s'] as num?)?.toInt() ?? 1;
    final mode = _mode;
    if (mode == 'tafsir') {
      // التفسير يكمل نفس السورة ونفس التفسير من نفس الثانية
      await TafsirSurahTile.play(
        context,
        s,
        at: Duration(milliseconds: (m['ms'] as num?)?.toInt() ?? 0),
        tafsirId: (m['t'] as num?)?.toInt(),
      );
      return;
    }
    // كل قسم يكمل بطريقته: «مع المصحف» يفتح المصحف، «صوت فقط» صوت بس
    if (mode == 'mushaf' || (mode != 'audio' && m['type'] == 'ayah')) {
      _openMushaf((
        s,
        m['type'] == 'ayah' ? (m['a'] as num?)?.toInt() ?? 1 : 1,
      ));
      return;
    }
    final r = widget.reciters.where((x) => x.id == m['reciter']).firstOrNull;
    if (r == null || m['type'] != 'surah') {
      // آخر شي كان ويا المصحف: بالصوت فقط نبدي نفس السورة من أولها
      await _playAudio(s, m);
      return;
    }
    final mo =
        r.moshafs.where((x) => x.id == m['moshaf']).firstOrNull ??
        r.defaultMoshaf;
    try {
      await PlayerService.playSurah(
        r,
        mo,
        s,
        at: Duration(milliseconds: (m['ms'] as num?)?.toInt() ?? 0),
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _last;
    final s = (m?['s'] as num?)?.toInt();
    String? where;
    if (m != null && s != null && s >= 1 && s <= 114) {
      final name = context.surahName(s, QuranService.surah(s).name);
      where = m['type'] == 'ayah' && _mode != 'audio'
          ? context.tr('listen_resume_ayah', {
              'surah': name,
              'a': context.num((m['a'] as num?)?.toInt() ?? 1),
            })
          : name;
    }
    final mode = _mode;
    if (mode == 'live' || mode == 'radio') return const SizedBox.shrink();
    return Padding(
      key: const ValueKey('listen_mushaf_card'),
      padding: const EdgeInsets.fromLTRB(11, 12, 11, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...[
            Row(
              children: [
                IconTile(
                  key: const ValueKey('listen_resume'),
                  icon: Icons.play_circle_fill_rounded,
                  label: context.tr('ltile_resume'),
                  color: AppColors.primary,
                  onTap: () => where != null
                      ? _resume(m!)
                      : showSnack(context, context.tr('ltile_resume_none')),
                ),
                IconTile(
                  key: const ValueKey('listen_pick_surah'),
                  icon: Icons.search_rounded,
                  label: context.tr('ltile_pick'),
                  color: const Color(0xFFA8742F),
                  onTap: _pickSurah,
                ),
              ],
            ),
            if (where != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(
                  '${context.tr('listen_resume')}: $where',
                  key: const ValueKey('listen_resume_where'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSoft, fontSize: 15),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// وين يبدي الاستماع لما يختار سورة: إذا هي نفس السورة اللي وقف بيها آخر
/// مرة (آية آية)، يكمل من نفس الآية. وإلا من أولها.
abstract final class ListenResume {
  static int ayahFor(Map<String, dynamic>? last, int surah) {
    if (last == null || last['type'] != 'ayah') return 1;
    if ((last['s'] as num?)?.toInt() != surah) return 1;
    final a = (last['a'] as num?)?.toInt() ?? 1;
    final count = QuranService.surah(surah).ayahCount;
    // خلّص السورة: يبدي من أولها
    if (a < 1 || a >= count) return 1;
    return a;
  }
}

/// قسم «التفسير»: سطر لكل سورة، ضغطة تشغّل تفسيرها الصوتي (المرخّص)
/// وضغطة ثانية توكّفه. وحده، ما يختلط ويا التلاوة.
class TafsirSurahTile extends StatefulWidget {
  const TafsirSurahTile({super.key, required this.surah});
  final int surah;

  /// يجيب رابط تفسير السورة ويشغّله (بالتفسير اللي اختاره، ومن [at]).
  /// يرجّع الرابط (null = ما متوفر)
  static Future<String?> play(
    BuildContext context,
    int surah, {
    Duration at = Duration.zero,
    int? tafsirId,
  }) async {
    final want = tafsirId ?? AppScope.read(context).tafsirAudioId;
    (String, String)? t;
    int? id;
    try {
      final list = await MediaApi.audioTafsirs();
      if (list.isNotEmpty) {
        id = MediaApi.pickAudioTafsir(list, want).$1;
        t = await MediaApi.audioTafsirFor(surah, tafsirId: id);
      }
    } catch (_) {
      t = null;
    }
    if (!context.mounted) return null;
    if (t == null || id == null) {
      showSnack(context, context.tr('audio_tafsir_none'));
      return null;
    }
    final name = context.surahName(surah, QuranService.surah(surah).name);
    try {
      await PlayerService.playTafsirSection(
        t.$1,
        context.tr('audio_tafsir_title', {'s': name}),
        surah: surah,
        tafsirId: id,
        subtitle: t.$2,
        at: at,
      );
      return t.$1;
    } catch (_) {
      if (context.mounted) showSnack(context, context.tr('net_error'));
      return null;
    }
  }

  @override
  State<TafsirSurahTile> createState() => _TafsirSurahTileState();
}

class _TafsirSurahTileState extends State<TafsirSurahTile> {
  bool _busy = false;
  String? _url;

  Future<void> _tap() async {
    if (_url != null && PlayerService.playingUrl.value == _url) {
      await PlayerService.stop();
      return;
    }
    setState(() => _busy = true);
    final u = await TafsirSurahTile.play(context, widget.surah);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _url = u ?? _url;
    });
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.surah;
    final name = context.surahName(n, QuranService.surah(n).name);
    return ValueListenableBuilder<String?>(
      valueListenable: PlayerService.playingUrl,
      builder: (context, playing, _) {
        final on = _url != null && playing == _url;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          child: Material(
            color: on ? AppColors.accentSoft : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: ValueKey('tafsir_surah_$n'),
              borderRadius: BorderRadius.circular(16),
              onTap: _busy ? null : _tap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.accent,
                      child: Text(
                        context.num(n),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_busy)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            on ? Icons.stop_rounded : Icons.play_arrow_rounded,
                            color: AppColors.primary,
                            size: 28,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            context.tr(on ? 'player_stop' : 'player_play'),
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// أقسام الاستماع الستة: مربع كبير لكل قسم بالاسم والأيقونة وسطر صغير،
/// ودوسة تفتح القسم بشاشته
class ListenSections extends StatelessWidget {
  const ListenSections({super.key, required this.onSelect});
  final void Function(String) onSelect;

  static const all = [
    (
      'mushaf',
      Icons.menu_book_rounded,
      'ltile_with_mushaf',
      Color(0xFF3E7C74),
      'lsec_mushaf_hint',
    ),
    (
      'tafsir',
      Icons.record_voice_over_rounded,
      'ltile_tafsir',
      Color(0xFF8A6BB0),
      'lsec_tafsir_hint',
    ),
    (
      'audio',
      Icons.headphones_rounded,
      'ltile_audio_only',
      Color(0xFFA8742F),
      'lsec_audio_hint',
    ),
    (
      'tajweed',
      Icons.school_rounded,
      'ltile_tajweed',
      Color(0xFF4F7A4A),
      'lsec_tajweed_hint',
    ),
    (
      'live',
      Icons.live_tv_rounded,
      'ltile_live',
      Color(0xFFB0605A),
      'lsec_live_hint',
    ),
    (
      'radio',
      Icons.radio_rounded,
      'ltile_radios',
      Color(0xFF6F8A9E),
      'lsec_radio_hint',
    ),
  ];

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('listen_mode_switch'),
    children: [
      for (final (v, icon, key, color, hint) in all)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              key: ValueKey('listen_mode_$v'),
              borderRadius: BorderRadius.circular(20),
              onTap: () => onSelect(v),
              child: Padding(
                // ١.١٥.١ (أحمد: «نزلة شوية... خلي قسم السادس ظاهر»):
                // البطاقات أصغر شوية حتى الست تبين بشاشة وحدة
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 27, color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(key),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr(hint),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const GoChevron(color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// قسم التفسير: يختار التفسير الصوتي (القارئ) من اللي موجود بالمصدر المرخّص
/// (أحمد ٢٥ ك١: «اختيار القارئ ايضا»)
class TafsirVoicePicker extends StatelessWidget {
  const TafsirVoicePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureBuilder<List<(int, String)>>(
      future: MediaApi.audioTafsirs().catchError((_) => <(int, String)>[]),
      builder: (context, snap) {
        final list = snap.data ?? const <(int, String)>[];
        if (list.isEmpty) return const SizedBox.shrink();
        final cur = MediaApi.pickAudioTafsir(list, s.tafsirAudioId).$1;
        return Padding(
          key: const ValueKey('tafsir_voice_picker'),
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('tafsir_voice_title'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final (id, name) in list)
                    ChoiceChip(
                      key: ValueKey('tafsir_voice_$id'),
                      label: Text(name),
                      selected: id == cur,
                      selectedColor: AppColors.accent,
                      onSelected: (_) => s.setTafsirAudioId(id),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
