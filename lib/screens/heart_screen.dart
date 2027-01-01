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
/// يفتح من زر بالرئيسية فوق «دعاء اليوم».
/// أحمد ١ ك٢ ٢٠٢٧ (صور الاختيار ٢ و٣ و٤: «صح بس اول واحد لا»): أول صفحة
/// الحالات التسع مربعات كبيرة، ومن يدوس حالة تنفتح صفحتها لحالها بيها
/// الآيات، وبعدها الأدعية والأذكار، وبعدها الأحاديث ورا بعض، بدون أقسام
/// يختار منها.
class HeartScreen extends StatelessWidget {
  const HeartScreen({super.key});

  /// أحمد ١ ك٢ ٢٠٢٧: «كل شي بيها صورة حلوة... ملونة»: كل حالة أيقونة
  /// تناسب معناها، بلون خاص بيها ودائرة فاتحة وراها.
  static const icons = <String, (IconData, Color)>{
    'worried': (Icons.cloud_rounded, Color(0xFF6F8FAF)),
    'afraid': (Icons.shield_rounded, Color(0xFF3F7CC9)),
    'sad': (Icons.water_drop_rounded, Color(0xFF3FA3C9)),
    'provision': (Icons.payments_rounded, Color(0xFF3C9D5D)),
    'sick': (Icons.healing_rounded, Color(0xFFE0606E)),
    'angry': (Icons.local_fire_department_rounded, Color(0xFFE8743B)),
    'lethargic': (Icons.battery_charging_full_rounded, Color(0xFFD69A2D)),
    'repent': (Icons.volunteer_activism, Color(0xFF8E6BBF)),
    'grateful': (Icons.wb_sunny_rounded, Color(0xFFF0A81C)),
  };

  @override
  Widget build(BuildContext context) {
    Widget cell(int i) {
      final st = kHeartStates[i];
      return Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          key: ValueKey('heart_${st.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => HeartStateScreen(index: i))),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Builder(
                    builder: (_) {
                      final (ic, col) =
                          icons[st.id] ??
                          (Icons.favorite_rounded, AppColors.primaryMid);
                      return Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: col.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(ic, size: 26, color: col),
                      );
                    },
                  ),
                  const SizedBox(height: 5),
                  Text(
                    context.tr('heart_${st.id}'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('heart_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
        children: [
          // أحمد ١ ك٢ ٢٠٢٧ («صغر مربع الاقسام»): ثلاث بالصف بدل اثنين
          for (var i = 0; i < kHeartStates.length; i += 3)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = i; j < i + 3; j++) ...[
                      if (j > i) const SizedBox(width: 10),
                      Expanded(
                        child: j < kHeartStates.length
                            ? cell(j)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// صفحة حالة وحدة: الآيات، الأدعية والأذكار، الأحاديث، ورا بعض
class HeartStateScreen extends StatelessWidget {
  const HeartStateScreen({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final st = kHeartStates[index.clamp(0, kHeartStates.length - 1)];
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('heart_${st.id}'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: [
          _Head(
            key: const ValueKey('heart_head_ayat'),
            icon: Icons.menu_book_rounded,
            label: context.tr('heart_ayat'),
            count: st.ayat.length,
          ),
          for (final (s, a) in st.ayat) _AyahCard(surah: s, ayah: a),
          _Head(
            key: const ValueKey('heart_head_duas'),
            icon: Icons.volunteer_activism,
            label: context.tr('heart_duas'),
            count: st.duas.length,
          ),
          for (final d in st.duas) _TextCard(item: d),
          _Head(
            key: const ValueKey('heart_head_hadith'),
            icon: Icons.format_quote_rounded,
            label: context.tr('heart_hadith'),
            count: st.hadith.length,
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

/// عنوان صغير فوق كل نوع، ويا عدده
class _Head extends StatelessWidget {
  const _Head({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
  });
  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 16, 6, 6),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryMid, size: 24),
          const SizedBox(width: 8),
          Flexible(
            flex: 3,
            child: Text(
              '$label (${context.num(count)})',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Divider(color: AppColors.primarySoft, thickness: 2)),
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
