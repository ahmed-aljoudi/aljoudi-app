import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/media_api.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'live_screen.dart';
import 'reciter_screen.dart';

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
      appBar: AppBar(title: Text(context.tr('listen_title'))),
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
