import 'package:material_ui/material_ui.dart';

import '../data/heart_states.dart';
import '../l10n/strings.dart';
import '../services/quran_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bar.dart';
import '../widgets/common.dart';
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
          const SizedBox(height: 6),
          SectionTitle(context.tr('heart_ayat'), icon: Icons.menu_book_rounded),
          for (final (s, a) in st.ayat) _AyahCard(surah: s, ayah: a),
          SectionTitle(
            context.tr('heart_duas'),
            icon: Icons.volunteer_activism,
          ),
          for (final d in st.duas) _TextCard(item: d),
          SectionTitle(
            context.tr('heart_hadith'),
            icon: Icons.format_quote_rounded,
          ),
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
