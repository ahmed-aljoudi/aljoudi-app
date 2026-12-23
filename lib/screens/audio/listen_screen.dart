import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/media_api.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../quran/quran_reader_screen.dart';
import 'live_screen.dart';
import 'reciter_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/surah_search_picker.dart';

/// تبويب الاستماع: القرّاء (مشهورين، من العراق، الكل) والبث المباشر
class ListenScreen extends StatefulWidget {
  const ListenScreen({super.key});
  @override
  State<ListenScreen> createState() => _ListenScreenState();
}

class _ListenScreenState extends State<ListenScreen> {
  late Future<List<Reciter>> _future;
  String _query = '';
  RecitationType? _type;

  @override
  void initState() {
    super.initState();
    _future = MediaApi.reciters();
  }

  void _reload() => setState(() => _future = MediaApi.reciters(refresh: true));

  void _open(Reciter r) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => ReciterScreen(reciter: r)));

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      // من تنفتح من مكان ثاني (مو من الشريط السفلي): شريط التشغيل هنا
      bottomNavigationBar: ModalRoute.of(context)?.canPop ?? false
          ? const PlayerBar()
          : null,
      appBar: JAppBar(title: Text(context.tr('listen_title'))),
      body: FutureBuilder<List<Reciter>>(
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
                _LiveCard(
                  onTap: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const LiveScreen())),
                ),
                if (!searching) MushafListenCard(reciters: all),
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
                  SectionTitle(
                    context.tr('reciters_featured'),
                    icon: Icons.star,
                  ),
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
                for (final r in filtered)
                  ReciterTile(reciter: r, onTap: () => _open(r)),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(30),
                    child: Text(
                      context.tr('no_results'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SourceNote(textKey: 'source_mp3quran'),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _typeKey(RecitationType? t) => switch (t) {
    null => 'type_all',
    RecitationType.murattal => 'type_murattal',
    RecitationType.mujawwad => 'type_mujawwad',
    RecitationType.muallim => 'type_muallim',
    RecitationType.other => 'type_all',
  };
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      decoration: BoxDecoration(
        gradient: AppColors.warmGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.white,
                  child: Icon(
                    Icons.sensors,
                    color: AppColors.primary,
                    size: 30,
                  ),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('live_title'),
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        context.tr('live_subtitle'),
                        style: TextStyle(color: AppColors.white, fontSize: 15),
                      ),
                    ],
                  ),
                ),
                GoChevron(color: AppColors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
  const MushafListenCard({super.key, required this.reciters});
  final List<Reciter> reciters;

  @override
  State<MushafListenCard> createState() => MushafListenCardState();
}

class MushafListenCardState extends State<MushafListenCard> {
  Map<String, dynamic>? _last;

  @override
  void initState() {
    super.initState();
    PlayerService.lastSession().then((m) {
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

  /// يختار سورة بالبحث، وبعدين: ويا المصحف (الصفحة تقلب) أو صوت بس
  Future<void> _pickSurah() async {
    final n = await showSurahSearchPicker(context);
    if (n == null || !mounted) return;
    final name = context.surahName(n, QuranService.surah(n).name);
    final mode = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('listen_mode_mushaf'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: () => Navigator.pop(ctx, 'mushaf'),
                icon: const Icon(Icons.auto_stories_rounded, size: 28),
                label: Text(
                  ctx.tr('listen_mode_mushaf'),
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                key: const ValueKey('listen_mode_audio'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: () => Navigator.pop(ctx, 'audio'),
                icon: const Icon(Icons.headphones_rounded, size: 28),
                label: Text(
                  ctx.tr('listen_mode_audio'),
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mode == null || !mounted) return;
    if (mode == 'mushaf') {
      _openMushaf((n, 1));
      return;
    }
    // صوت بس: آخر قارئ سمعه، وإذا ما اكو أول قارئ بالقائمة
    final m = _last;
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
  Future<void> _resume(Map<String, dynamic> m) async {
    final s = (m['s'] as num?)?.toInt() ?? 1;
    if (m['type'] == 'ayah') {
      _openMushaf((s, (m['a'] as num?)?.toInt() ?? 1));
      return;
    }
    final r = widget.reciters.where((x) => x.id == m['reciter']).firstOrNull;
    if (r == null) return;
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
      where = m['type'] == 'ayah'
          ? context.tr('listen_resume_ayah', {
              'surah': name,
              'a': context.num((m['a'] as num?)?.toInt() ?? 1),
            })
          : name;
    }
    return Card(
      key: const ValueKey('listen_mushaf_card'),
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.menu_book_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('listen_with_mushaf'),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('listen_with_mushaf_hint'),
              style: TextStyle(color: AppColors.textSoft),
            ),
            const SizedBox(height: 10),
            if (where != null)
              FilledButton.icon(
                key: const ValueKey('listen_resume'),
                onPressed: () => _resume(m!),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text('${context.tr('listen_resume')}: $where'),
              ),
            const SizedBox(height: 6),
            FilledButton.tonalIcon(
              key: const ValueKey('listen_pick_surah'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _pickSurah,
              icon: const Icon(Icons.search_rounded),
              label: Text(
                context.tr('listen_pick_surah'),
                style: const TextStyle(fontSize: 17),
              ),
            ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              key: const ValueKey('listen_from_start'),
              onPressed: () => _openMushaf((1, 1)),
              icon: const Icon(Icons.auto_stories_rounded),
              label: Text(
                '${context.tr('listen_with_mushaf')}: '
                '${context.tr('listen_from_start')}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
