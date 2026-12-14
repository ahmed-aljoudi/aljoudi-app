import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../data/daily_duas.dart';
import '../services/prayer_service.dart';
import '../services/quran_service.dart';
import '../services/settings_service.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'contact_screen.dart';
import 'prayer_times_screen.dart';
import 'settings_screen.dart';
import 'share_app_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // نحدّث العد التنازلي كل ثانية
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = PrayerService.now();
    final today = PrayerService.today(s);
    final next = PrayerService.next(s);
    final remaining = next.time.difference(now);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appNameAr),
        leading: IconButton(
          tooltip: 'شارك التطبيق',
          icon: const Icon(Icons.volunteer_activism),
          onPressed: () => _push(const ShareAppScreen()),
        ),
        actions: [
          IconButton(
            tooltip: 'الإعدادات',
            icon: const Icon(Icons.settings),
            onPressed: () => _push(const SettingsScreen()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _Header(
            cityName: s.city.name,
            now: now,
            next: next,
            remaining: remaining,
          ),
          _PrayerList(
            today: today,
            next: next,
            onTap: () => _push(const PrayerTimesScreen()),
          ),
          const SectionTitle('دعاء اليوم', icon: Icons.auto_awesome),
          _DailyDuaCard(date: now),
          const SectionTitle('الأقسام', icon: Icons.grid_view_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.95,
              children: [
                BigTile(
                  icon: Icons.menu_book_rounded,
                  label: 'القرآن الكريم',
                  onTap: () => widget.onOpenTab(1),
                ),
                BigTile(
                  icon: Icons.wb_twilight_rounded,
                  label: 'الأذكار',
                  onTap: () => widget.onOpenTab(2),
                ),
                BigTile(
                  icon: Icons.radio_button_checked,
                  label: 'المسبحة',
                  onTap: () => widget.onOpenTab(3),
                ),
                BigTile(
                  icon: Icons.explore_rounded,
                  label: 'اتجاه القبلة',
                  onTap: () => widget.onOpenTab(4),
                ),
                BigTile(
                  icon: Icons.access_time_filled,
                  label: 'مواقيت الأسبوع',
                  onTap: () => _push(const PrayerTimesScreen()),
                ),
                BigTile(
                  icon: Icons.volunteer_activism,
                  label: 'شارك التطبيق',
                  onTap: () => _push(const ShareAppScreen()),
                ),
                BigTile(
                  icon: Icons.forum_rounded,
                  label: 'تواصل معنا',
                  onTap: () => _push(const ContactScreen()),
                ),
                BigTile(
                  icon: Icons.settings,
                  label: 'الإعدادات',
                  onTap: () => _push(const SettingsScreen()),
                ),
                BigTile(
                  icon: Icons.info_outline,
                  label: 'عن التطبيق',
                  onTap: () => _push(const AboutScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const GoldDivider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text(
              AppConfig.dedication,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.duaFont,
                fontSize: 19,
                color: AppColors.greenMid,
                height: 1.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.cityName,
    required this.now,
    required this.next,
    required this.remaining,
  });
  final String cityName;
  final DateTime now;
  final NextPrayer next;
  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    final hijri = HijriCalendar.fromDate(
      DateTime(now.year, now.month, now.day),
    );
    final hijriText =
        '${Arabic.digits(hijri.hDay)} ${hijri.longMonthName} ${Arabic.digits(hijri.hYear)} هـ';
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.green, AppColors.greenMid],
        ),
        border: Border.all(color: AppColors.gold, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: AppColors.gold, size: 22),
              const SizedBox(width: 4),
              Text(
                cityName,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                Arabic.weekday(now),
                style: const TextStyle(
                  color: AppColors.goldLight,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            hijriText,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            Arabic.gregorian(now),
            style: const TextStyle(color: AppColors.goldLight, fontSize: 16),
          ),
          const SizedBox(height: 14),
          const GoldDivider(width: 160),
          const SizedBox(height: 12),
          Text(
            'الصلاة القادمة: ${next.prayer.ar}',
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'الأذان ${Arabic.time12(next.time)}',
            style: const TextStyle(color: AppColors.goldLight, fontSize: 19),
          ),
          const SizedBox(height: 10),
          Text(
            Arabic.countdown(remaining),
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 46,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          const Text(
            'الوقت المتبقي',
            style: TextStyle(color: AppColors.white, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _PrayerList extends StatelessWidget {
  const _PrayerList({
    required this.today,
    required this.next,
    required this.onTap,
  });
  final DayTimes today;
  final NextPrayer next;
  final VoidCallback onTap;

  static const _icons = {
    PrayerName.fajr: Icons.nights_stay_outlined,
    PrayerName.sunrise: Icons.wb_twilight,
    PrayerName.dhuhr: Icons.wb_sunny,
    PrayerName.asr: Icons.wb_sunny_outlined,
    PrayerName.maghrib: Icons.brightness_4,
    PrayerName.isha: Icons.dark_mode,
  };

  @override
  Widget build(BuildContext context) {
    final sameDay = next.time.day == today.date.day;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            for (final p in PrayerName.values)
              _row(p, today.times[p]!, sameDay && next.prayer == p),
            TextButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.calendar_month, color: AppColors.green),
              label: const Text(
                'مواقيت الأسبوع',
                style: TextStyle(
                  fontSize: 17,
                  color: AppColors.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(PrayerName p, DateTime t, bool highlight) {
    final small = !p.isPrayer;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: small ? 6 : 10),
      decoration: BoxDecoration(
        color: highlight ? AppColors.goldLight : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            _icons[p],
            color: small ? AppColors.textSoft : AppColors.green,
            size: small ? 22 : 28,
          ),
          const SizedBox(width: 12),
          Text(
            p.ar,
            style: TextStyle(
              fontSize: small ? 18 : 22,
              fontWeight: FontWeight.w700,
              color: small ? AppColors.textSoft : AppColors.green,
            ),
          ),
          const Spacer(),
          Text(
            Arabic.time12(t),
            style: TextStyle(
              fontSize: small ? 18 : 23,
              fontWeight: FontWeight.w700,
              color: small ? AppColors.textSoft : AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyDuaCard extends StatelessWidget {
  const _DailyDuaCard({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final ref = duaForDate(date);
    final text = QuranService.versesText(ref.surah, ref.from, ref.to);
    final reference = QuranService.reference(ref.surah, ref.from, ref.to);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.quranFont,
                fontSize: 24,
                height: 2.0,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              reference,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: AppColors.greenMid),
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Builder(
                  builder: (btnCtx) => TextButton.icon(
                    onPressed: () => ShareService.shareText(
                      btnCtx,
                      text,
                      reference: reference,
                    ),
                    icon: const Icon(Icons.share, color: AppColors.green),
                    label: const Text(
                      'مشاركة',
                      style: TextStyle(
                        fontSize: 18,
                        color: AppColors.green,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: '$text\n[$reference]'),
                    );
                    if (context.mounted) showSnack(context, 'تم نسخ الدعاء');
                  },
                  icon: const Icon(Icons.copy, color: AppColors.green),
                  label: const Text(
                    'نسخ',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppColors.green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
