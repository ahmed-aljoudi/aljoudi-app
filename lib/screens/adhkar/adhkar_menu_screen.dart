import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../services/settings_service.dart';
import '../../widgets/common.dart';
import '../../widgets/scene_art.dart';
import '../prayer_tasbeeh_screen.dart';
import '../tasbeeh_screen.dart';
import 'adhkar_list_screen.dart';

/// قائمة أقسام الأذكار، مقسّمة مجموعات: اليوم والليلة، الصلاة، المناسبات، الأدعية.
/// شكلين يختار بيناتهم: بطاقات بمناظر هادئة (الافتراضي) أو قائمة.
/// فوك: بحث، وصف اختصارات (المسبحة، التسبيح بعد الصلاة، آخر قسم فتحته).
class AdhkarMenuScreen extends StatefulWidget {
  const AdhkarMenuScreen({super.key});

  static const _icons = {
    'morning': Icons.wb_sunny_rounded,
    'evening': Icons.nights_stay_rounded,
    'waking': Icons.alarm_on_rounded,
    'sleep': Icons.bedtime_rounded,
    'fajr': Icons.wb_twilight_rounded,
    'adhan': Icons.campaign_rounded,
    'wudu': Icons.water_drop_rounded,
    'mosque': Icons.mosque_rounded,
    'in_prayer': Icons.self_improvement_rounded,
    'after_fajr': Icons.wb_twilight_rounded,
    'after_dhuhr': Icons.wb_sunny_rounded,
    'after_asr': Icons.light_mode_outlined,
    'after_maghrib': Icons.brightness_6_rounded,
    'after_isha': Icons.nights_stay_outlined,
    'duha': Icons.light_mode_rounded,
    'night': Icons.dark_mode_rounded,
    'travel': Icons.directions_car_rounded,
    'home': Icons.home_rounded,
    'food': Icons.restaurant_rounded,
    'weather': Icons.thunderstorm_rounded,
    'sick': Icons.healing_rounded,
    'occasions': Icons.people_alt_rounded,
    'distress': Icons.favorite_rounded,
    'chosen_duas': Icons.volunteer_activism_rounded,
    'istighfar': Icons.spa_rounded,
    'tasbih': Icons.auto_awesome_rounded,
    'great_counts': Icons.all_inclusive_rounded,
    'salawat': Icons.brightness_7_rounded,
    'istikhara': Icons.alt_route_rounded,
  };

  static const _groupKeys = {
    AdhkarGroup.day: 'adhkar_g_day',
    AdhkarGroup.prayer: 'adhkar_g_prayer',
    AdhkarGroup.life: 'adhkar_g_life',
    AdhkarGroup.duas: 'adhkar_g_duas',
  };

  static void open(BuildContext context, String id) {
    final c = adhkarById(id);
    if (c == null) return;
    AppScope.read(context).setLastAdhkarId(c.id);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => AdhkarListScreen(category: c)));
  }

  @override
  State<AdhkarMenuScreen> createState() => _AdhkarMenuScreenState();
}

class _AdhkarMenuScreenState extends State<AdhkarMenuScreen> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// نشيل التشكيل والهمزات حتى البحث يلكى الكلمة بأي كتابة
  static String _norm(String t) => t
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cards = s.adhkarCards;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('adhkar_title')),
        actions: [
          IconButton(
            tooltip: context.tr(
              cards ? 'adhkar_view_list' : 'adhkar_view_cards',
            ),
            icon: Icon(
              cards ? Icons.view_list_rounded : Icons.view_carousel_rounded,
            ),
            onPressed: () => s.setAdhkarCards(!cards),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: InputDecoration(
                hintText: context.tr('adhkar_search'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _q.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          setState(() => _q = '');
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                isDense: true,
              ),
            ),
          ),
          if (_q.isNotEmpty)
            ..._results(context)
          else if (cards) ...[
            _QuickTiles(last: s.lastAdhkarId),
            for (final g in AdhkarGroup.values) ..._cardsGroup(context, g),
          ] else
            for (final g in AdhkarGroup.values) ...[
              _groupTitle(context, g),
              for (final c in kAdhkar.where((c) => c.group == g))
                _CategoryCard(category: c, icon: AdhkarMenuScreen._icons[c.id]),
            ],
        ],
      ),
    );
  }

  Widget _groupTitle(BuildContext context, AdhkarGroup g) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
    child: Text(
      context.tr(AdhkarMenuScreen._groupKeys[g]!),
      style: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
    ),
  );

  List<Widget> _cardsGroup(BuildContext context, AdhkarGroup g) {
    final list = kAdhkar.where((c) => c.group == g).toList();
    final big = g == AdhkarGroup.duas;
    return [
      _groupTitle(context, g),
      SizedBox(
        height: big ? 300 : 186,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) =>
              big ? _DuaCard(category: list[i]) : _SceneCard(category: list[i]),
        ),
      ),
    ];
  }

  List<Widget> _results(BuildContext context) {
    final q = _norm(_q);
    final out = <Widget>[];
    for (final c in kAdhkar) {
      final head = _norm(
        '${c.title} ${c.subtitle} ${c.titleEn} ${c.subtitleEn}',
      );
      final hits = [
        for (final d in [...c.items, ...c.more])
          if (_norm('${d.title ?? ''} ${d.text ?? ''}').contains(q)) d,
      ];
      if (!head.contains(q) && hits.isEmpty) continue;
      out.add(
        ListTile(
          leading: SizedBox(
            width: 56,
            height: 40,
            child: SceneArt(sceneFor(c.id), radius: 10),
          ),
          title: Text(c.titleFor(context.isAr)),
          subtitle: Text(
            hits.isEmpty
                ? c.subtitleFor(context.isAr)
                : (hits.first.title ?? hits.first.text ?? '').replaceAll(
                    '\n',
                    ' ',
                  ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: GoChevron(color: AppColors.accent),
          onTap: () => AdhkarMenuScreen.open(context, c.id),
        ),
      );
    }
    if (out.isEmpty) {
      out.add(
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            context.tr('adhkar_search_none'),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSoft),
          ),
        ),
      );
    }
    return out;
  }
}

/// صف الاختصارات: المسبحة، التسبيح بعد الصلاة، وآخر قسم فتحته
class _QuickTiles extends StatelessWidget {
  const _QuickTiles({required this.last});
  final String last;

  @override
  Widget build(BuildContext context) {
    final found = last.isEmpty ? null : adhkarById(last);
    final lastCat = [?found];
    Widget tile(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.accent.withValues(alpha: 0.15),
                child: Icon(icon, color: AppColors.accent, size: 26),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          tile(
            Icons.radio_button_checked_rounded,
            context.tr('adhkar_quick_tasbeeh'),
            () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const TasbeehScreen())),
          ),
          tile(
            Icons.mosque_rounded,
            context.tr('adhkar_quick_after_prayer'),
            () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PrayerTasbeehScreen()),
            ),
          ),
          tile(
            Icons.bookmark_rounded,
            lastCat.isEmpty
                ? context.tr('adhkar_quick_morning')
                : context.tr('adhkar_quick_last'),
            () => AdhkarMenuScreen.open(
              context,
              lastCat.isEmpty ? 'morning' : lastCat.first.id,
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة قسم: منظر هادئ مرسوم، واسم القسم، وعدد الأذكار
class _SceneCard extends StatelessWidget {
  const _SceneCard({required this.category});
  final AdhkarCategory category;

  @override
  Widget build(BuildContext context) {
    final c = category;
    final n = c.items.length + c.more.length;
    return SizedBox(
      width: 170,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => AdhkarMenuScreen.open(context, c.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(width: 170, child: SceneArt(sceneFor(c.id))),
            ),
            const SizedBox(height: 6),
            Text(
              c.titleFor(context.isAr),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              context.tr('adhkar_count', {'n': context.num(n)}),
              maxLines: 1,
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة دعاء كبيرة: منظر، اسم، سطر قصير عنه، وزر "اقرأ"
class _DuaCard extends StatelessWidget {
  const _DuaCard({required this.category});
  final AdhkarCategory category;

  @override
  Widget build(BuildContext context) {
    final c = category;
    return SizedBox(
      width: 250,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 120,
              width: 250,
              child: SceneArt(sceneFor(c.id), radius: 0),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.titleFor(context.isAr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        c.subtitleFor(context.isAr),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSoft,
                          height: 1.4,
                        ),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.tonal(
                        onPressed: () => AdhkarMenuScreen.open(context, c.id),
                        child: Text(context.tr('adhkar_read')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.icon});
  final AdhkarCategory category;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = category;
    final n = c.items.length + c.more.length;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => AdhkarMenuScreen.open(context, c.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary,
                child: Icon(
                  icon ?? Icons.menu_book_rounded,
                  color: AppColors.accent,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.titleFor(context.isAr),
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      c.subtitleFor(context.isAr),
                      style: TextStyle(fontSize: 16, color: AppColors.textSoft),
                    ),
                    Text(
                      context.tr('adhkar_count', {'n': context.num(n)}),
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              GoChevron(color: AppColors.accent),
            ],
          ),
        ),
      ),
    );
  }
}
