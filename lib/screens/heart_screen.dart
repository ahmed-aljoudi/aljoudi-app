import 'package:material_ui/material_ui.dart';

import '../data/heart_states.dart';
import '../l10n/strings.dart';
import '../services/quran_service.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bar.dart';
import '../widgets/mini_player.dart';

/// «كيف حال قلبك اليوم؟» (أحمد ٣١ ك١: «اعتمدها»، والقائمة معتمدة كلها):
/// يختار حاله، وتطلع له آيات وأدعية وحديث يطمّن، كلها ويا مصادرها.
/// يفتح من زر بالرئيسية فوق «دعاء اليوم»، والزر مطفّى بالأصل.
class HeartScreen extends StatefulWidget {
  const HeartScreen({super.key, this.initial = 0});
  final int initial;

  @override
  State<HeartScreen> createState() => _HeartScreenState();
}

class _HeartScreenState extends State<HeartScreen> {
  late int _i = widget.initial.clamp(0, kHeartStates.length - 1);

  /// القسم داخل الحالة: ٠ آيات، ١ أدعية، ٢ أحاديث (أحمد ٣١ ك١: «سويها ايضا
  /// بداخلها اقسام»)
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final st = kHeartStates[_i];
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('heart_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < kHeartStates.length; i++)
                ChoiceChip(
                  key: ValueKey('heart_${kHeartStates[i].id}'),
                  label: Text(
                    context.tr('heart_${kHeartStates[i].id}'),
                    style: const TextStyle(fontSize: 16),
                  ),
                  selected: i == _i,
                  onSelected: (_) => setState(() => _i = i),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _Tabs(
            tab: _tab,
            counts: [st.ayat.length, st.duas.length, st.hadith.length],
            onTap: (t) => setState(() => _tab = t),
          ),
          const SizedBox(height: 6),
          if (_tab == 0)
            for (final (s, a) in st.ayat) _AyahCard(surah: s, ayah: a)
          else if (_tab == 1)
            for (final d in st.duas) _TextCard(item: d)
          else
            for (final h in st.hadith) _TextCard(item: h, hadith: true),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
            child: Text(
              context.tr('heart_sources'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppColors.textSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _AyahCard extends StatelessWidget {
  const _AyahCard({required this.surah, required this.ayah});
  final int surah;
  final int ayah;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: ValueKey('heart_ayah_$surah:$ayah'),
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          children: [
            Text(
              '﴿${AppTheme.qt(QuranService.verse(surah, ayah, stripBasmala: true))}﴾',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: AppTheme.quranFont,
                fontSize: 22,
                height: 1.9,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${context.surahName(surah, QuranService.surah(surah).name)} · '
              '${context.tr('ayah_n', {'n': context.num(ayah)})}',
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.item, this.hadith = false});
  final HeartText item;
  final bool hadith;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.partOf)
              Text(
                context.tr('heart_part_of'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryMid,
                ),
              ),
            Text(
              hadith ? '«${item.text}»' : item.text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: AppTheme.duaFont,
                fontSize: 21,
                height: 1.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.source,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
            if (item.url != null)
              Center(
                child: InkWell(
                  key: ValueKey('heart_src_${item.url}'),
                  onTap: () => ShareService.openUrl(item.url!),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 8,
                    ),
                    child: Text(
                      context.tr('heart_enc_source'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.primaryMid,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// زر الرئيسية فوق «دعاء اليوم»
class HeartHomeButton extends StatelessWidget {
  const HeartHomeButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: OutlinedButton.icon(
        key: const ValueKey('home_heart'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: AppColors.primaryMid, width: 1.4),
        ),
        icon: const Icon(Icons.favorite_rounded, color: Color(0xFFC0546A)),
        label: Text(
          context.tr('heart_title'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        onPressed: onTap,
      ),
    );
  }
}

/// ثلاث أقسام داخل الحالة، كل واحد بعدده
class _Tabs extends StatelessWidget {
  const _Tabs({required this.tab, required this.counts, required this.onTap});
  final int tab;
  final List<int> counts;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.menu_book_rounded,
      Icons.volunteer_activism,
      Icons.format_quote_rounded,
    ];
    const keys = ['heart_ayat', 'heart_duas', 'heart_hadith'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: GestureDetector(
                key: ValueKey('heart_tab_$i'),
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    color: i == tab ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icons[i],
                        size: 22,
                        color: i == tab
                            ? AppColors.white
                            : AppColors.primaryMid,
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${context.tr(keys[i])} (${context.num(counts[i])})',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: i == tab
                                ? AppColors.white
                                : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
