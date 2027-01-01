import 'package:material_ui/material_ui.dart';

import '../data/heart_states.dart';
import '../data/wish_states.dart';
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
  const HeartScreen({super.key, this.wishes = false});

  /// أحمد ١ ك٢ ٢٠٢٧: «ماذا تتمنى من الله اليوم؟» قسم لحاله بنفس الشكل،
  /// حاجاته بمربعات ومن يدوس وحدة تنفتح صفحتها.
  final bool wishes;

  List<HeartState> get _states => wishes ? kWishStates : kHeartStates;
  String get _prefix => wishes ? 'wish_' : 'heart_';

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

  /// أيقونة ولون لكل حاجة (أحمد: «السفر علامة الطيارة، عدالة ميزان...»)
  static const wishIcons = <String, (IconData, Color)>{
    'nar': (Icons.health_and_safety_rounded, Color(0xFFD9534F)),
    'janna': (Icons.park_rounded, Color(0xFF2E9E6A)),
    'khatima': (Icons.hourglass_bottom_rounded, Color(0xFF7D6BB8)),
    'hidaya': (Icons.explore_rounded, Color(0xFF2F8FB0)),
    'hubb': (Icons.favorite_rounded, Color(0xFFD65A86)),
    'quran': (Icons.menu_book_rounded, Color(0xFF2E7D5B)),
    'ilm': (Icons.school_rounded, Color(0xFF3B6FC4)),
    'dayn': (Icons.account_balance_wallet_rounded, Color(0xFF9A6A3A)),
    'baraka': (Icons.spa_rounded, Color(0xFF4FA35A)),
    'qarar': (Icons.alt_route_rounded, Color(0xFF5C7CBA)),
    'zawaj': (Icons.diamond_rounded, Color(0xFFC77DBA)),
    'dhurriya': (Icons.child_care_rounded, Color(0xFFE59A3C)),
    'sakina': (Icons.home_rounded, Color(0xFF3FA39B)),
    'islah': (Icons.handshake_rounded, Color(0xFFCF8A3A)),
    'walidayn': (Icons.family_restroom_rounded, Color(0xFFB5656A)),
    'safar': (Icons.flight_rounded, Color(0xFF3F8FD1)),
    'adl': (Icons.balance_rounded, Color(0xFF6B7A8F)),
    'waqt': (Icons.schedule_rounded, Color(0xFFD69A2D)),
    'fitan': (Icons.gpp_good_rounded, Color(0xFF4A6FA5)),
    'khuluq': (Icons.sentiment_satisfied_alt_rounded, Color(0xFFE0A23B)),
    'qalb': (Icons.self_improvement_rounded, Color(0xFFC0546A)),
  };

  @override
  Widget build(BuildContext context) {
    final states = _states;
    final iconMap = wishes ? wishIcons : icons;
    Widget cell(int i) {
      final st = states[i];
      return Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          key: ValueKey('$_prefix${st.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => HeartStateScreen(index: i, wishes: wishes),
            ),
          ),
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
                          iconMap[st.id] ??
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
                    context.tr('$_prefix${st.id}'),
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
      appBar: JAppBar(
        title: Text(context.tr(wishes ? 'wish_title' : 'heart_title')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
        children: [
          // أحمد ١ ك٢ ٢٠٢٧ («صغر مربع الاقسام»): ثلاث بالصف بدل اثنين
          for (var i = 0; i < states.length; i += 3)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = i; j < i + 3; j++) ...[
                      if (j > i) const SizedBox(width: 10),
                      Expanded(
                        child: j < states.length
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
  const HeartStateScreen({super.key, required this.index, this.wishes = false});
  final int index;
  final bool wishes;

  @override
  Widget build(BuildContext context) {
    final states = wishes ? kWishStates : kHeartStates;
    final st = states[index.clamp(0, states.length - 1)];
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr('${wishes ? 'wish_' : 'heart_'}${st.id}')),
      ),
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
                fontFamilyFallback: AppTheme.quranFallback,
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

/// مستطيل الرئيسية فوق «دعاء اليوم»: «كيف حال قلبك اليوم؟» وجواته
/// «ماذا تتمنى من الله اليوم؟» (أحمد ١ ك٢ ٢٠٢٧: «نفس المستطيل»، بأيقونة
/// يدين الدعاء).
class HeartHomeButton extends StatelessWidget {
  const HeartHomeButton({super.key, required this.onTap, required this.onWish});
  final VoidCallback onTap;
  final VoidCallback onWish;

  @override
  Widget build(BuildContext context) {
    Widget row(
      Key key,
      IconData icon,
      Color color,
      String label,
      VoidCallback f,
    ) => InkWell(
      key: key,
      onTap: f,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.primaryMid),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primaryMid, width: 1.4),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              row(
                const ValueKey('home_heart'),
                Icons.favorite_rounded,
                const Color(0xFFC0546A),
                context.tr('heart_title'),
                onTap,
              ),
              Divider(height: 1, color: AppColors.primarySoft),
              row(
                const ValueKey('home_wish'),
                Icons.volunteer_activism,
                const Color(0xFF8E6BBF),
                context.tr('wish_title'),
                onWish,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
