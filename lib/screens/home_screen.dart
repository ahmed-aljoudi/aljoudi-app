import 'qibla_screen.dart';
import 'lessons/lessons_screen.dart';
import 'library/library_screen.dart';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../data/daily_content.dart';
import '../data/daily_duas.dart';
import '../services/user_background.dart';
import '../data/fasting_data.dart';
import '../l10n/strings.dart';
import '../services/prayer_service.dart';
import '../services/quran_service.dart';
import '../services/settings_service.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../theme/scenes.dart';
import 'settings/reliability_screen.dart';
import 'settings/alert_sounds_screen.dart';
import 'settings/home_customize_screen.dart';
import '../data/home_tiles.dart';
import '../utils/arabic.dart';
import '../widgets/hourglass.dart';
import 'wasaya/wasaya_screen.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'goals/goals_screen.dart';
import 'goals/today_screen.dart';
import '../services/day_summary.dart';
import 'friday/friday_screen.dart';
import 'places/places_screen.dart';
import 'kids/kids_screen.dart';
import 'prayers/prayer_types_screen.dart';
import 'guide_screen.dart';
import 'fasting/fasting_screen.dart';
import 'hadith/hadith_screens.dart';
import 'fasting/ramadan_screen.dart';
import 'contact_screen.dart';
import 'heart_screen.dart';
import 'prayer_times_screen.dart';
import 'settings_screen.dart';
import 'share_app_screen.dart';
import '../widgets/app_bar.dart';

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

  void _openTile(String id) {
    switch (id) {
      case 'hadith':
        _push(const HadithHomeScreen());
      case 'library':
        _push(const LibraryScreen());
      case 'lessons':
        _push(const LessonsScreen());
      case 'goals':
        _push(const GoalsScreen());
      case 'friday':
        _push(const FridayScreen());
      case 'kids':
        _push(const KidsScreen());
      case 'prayers':
        _push(const PrayerTypesScreen());
      case 'wasaya':
        _push(const WasayaScreen());
      case 'car':
        // «تذكير بالأماكن»: السيارة والبيت والمسجد بمكان واحد
        _push(const PlacesScreen());
      case 'qibla':
        // القبلة صارت أيقونة بالرئيسية (مو بالشريط تحت)
        _push(const QiblaScreen());
      case 'ramadan':
        _push(const RamadanScreen());
      case 'fasting':
        _push(const FastingScreen());
      case 'share':
        _push(const ShareAppScreen());
      case 'contact':
        _push(const ContactScreen());
      case 'guide':
        _push(const GuideScreen());
      case 'about':
        _push(const AboutScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = PrayerService.now();
    final today = PrayerService.today(s);
    final next = PrayerService.next(s);
    final remaining = next.time.difference(now);
    // الأقسام اللي بالرئيسية، واللي يشيلها يرجّعها من «تعديل» (أحمد ٣١ ك١: «كل الأقسام» تكرار، «شيله»)
    final chosen = (s.homeMain ?? kHomeMainDefault).toSet();
    final all = orderedHomeTiles(s.homeOrder);
    final main = [
      for (final t in all)
        if (chosen.contains(t.id)) t,
    ];
    // الخط الكبير: مربعين بالسطر حتى ما تنكص الكلمات، إلا إذا اختار العدد بنفسه
    final bigText = MediaQuery.textScalerOf(context).scale(10) > 13;
    final cols = s.homeColsSet ? s.homeCols : (bigText ? 2 : s.homeCols);

    return Scaffold(
      appBar: JAppBar(
        title: Text(context.isAr ? AppConfig.appNameAr : AppConfig.appNameEn),
        actions: [
          SettingsGearButton(
            key: const ValueKey('home_settings'),
            onPressed: () => _push(const SettingsScreen()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _Header(
            cityName: s.city.localName(context.lang),
            now: now,
            next: next,
            remaining: remaining,
          ),
          // وضع رمضان: قبل رمضان بيومين لحد آخر يوم، ويختفي بعد العيد
          if (s.ramadanAuto &&
              Fasting.ramadanSeason(now, s.hijriOffset) != null)
            _RamadanBanner(now: now, onTap: () => _push(const RamadanScreen())),
          if (!s.homeHidden.contains('card_prayers'))
            _PrayerList(
              today: today,
              next: next,
              onTap: () => _push(const PrayerTimesScreen()),
            ),
          const ReliabilityNudge(),
          if (!s.homeHidden.contains('card_today'))
            _TodayCard(onTap: () => _push(const TodayScreen())),
          // أحمد ٣١ ك١: «كيف حال قلبك اليوم؟» فوق «دعاء اليوم»، اختياري
          if (s.heartOn)
            HeartHomeButton(
              onTap: () => _push(const HeartScreen()),
              onWish: () => _push(const HeartScreen(wishes: true)),
            ),
          if (!s.homeHidden.contains('card_dua')) ...[
            SectionTitle(
              context.tr('home_daily_dua'),
              icon: Icons.auto_awesome,
            ),
            _DailyDuasCard(date: now),
          ],
          // أحمد ٢٩ ك١: «طلّعه بالرئيسية»: حديث اليوم تحت دعاء اليوم، يتبدّل
          // نص الليل بتوقيت الهاتف، من الأحاديث الصحيحة الموجودة ويا مصادرها
          if (!s.homeHidden.contains('card_hadith')) ...[
            SectionTitle(
              context.tr('notif_hadith_title'),
              icon: Icons.menu_book_rounded,
            ),
            _DailyHadithCard(date: now),
          ],
          SectionTitle(
            context.tr('home_sections'),
            icon: Icons.grid_view_rounded,
            // أحمد ٣١ ك١: القلم ما يبين إنه إعدادات، فصار ترس ويا كلمة «تعديل»
            trailing: Semantics(
              button: true,
              label: context.tr('home_custom_title'),
              excludeSemantics: true,
              child: TextButton.icon(
                key: const ValueKey('home_customize'),
                onPressed: () => _push(const HomeCustomizeScreen()),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryMid,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.settings_rounded, size: 22),
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Text(
                    context.tr('home_edit'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.2),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: cols == 4 ? 0.82 : 0.95,
              children: [
                for (final t in main)
                  BigTile(
                    key: ValueKey('home_tile_${t.id}'),
                    icon: t.icon,
                    label: context.tr(t.labelKey),
                    onTap: () => _openTile(t.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// العدّ التنازلي بالشكل اللي اختاره من الإعدادات (الحالي، أبيض، شريط غامق)
class _Countdown extends StatelessWidget {
  const _Countdown({
    required this.remaining,
    required this.size,
    required this.spacing,
  });
  final Duration remaining;
  final double size;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final look = AppScope.of(context).countdownLook;
    final text = Text(
      Arabic.countdown(remaining, arabicDigits: context.isAr),
      key: const ValueKey('home_countdown'),
      textDirection: TextDirection.ltr,
      style: TextStyle(
        color: look == 'current' ? AppColors.accent : AppColors.white,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: spacing,
      ),
    );
    if (look != 'strip') return text;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        child: text,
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
    // ويا تعديل التاريخ الهجري اللي اختاره المستخدم (مثل شاشة الصيام والويدجت)
    final hijri =
        Fasting.hijri(now, AppScope.of(context).hijriOffset) ??
        HijriCalendar.fromDate(DateTime(now.year, now.month, now.day));
    final hijriText = context.tr('home_hijri_date', {
      'd': context.num(hijri.hDay),
      'm': context.isAr
          ? hijri.longMonthName
          : Arabic.hijriMonthEn(hijri.hMonth),
      'y': context.num(hijri.hYear),
    });
    final scene = sceneById(AppScope.of(context).homeScene);
    final photo = AppScope.of(context).homeScene == UserBackground.sceneId
        ? UserBackground.file(AppScope.of(context))
        : null;
    final hasBg = scene != null || photo != null;
    final deco = AppDeco.colored();
    final radius = deco.borderRadius as BorderRadius;
    final content = Padding(
      padding: EdgeInsets.fromLTRB(18, hasBg ? 56 : 16, 18, 20),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.location_on, color: AppColors.accent, size: 22),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  cityName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Arabic.weekdayFor(now, context.lang),
                style: TextStyle(color: AppColors.onColorSoft, fontSize: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            hijriText,
            style: TextStyle(
              color: AppColors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            Arabic.gregorianFor(now, context.lang),
            style: TextStyle(color: AppColors.onColorSoft, fontSize: 16),
          ),
          const SizedBox(height: 14),
          const GoldDivider(width: 160),
          const SizedBox(height: 12),
          Text(
            context.tr('home_next_prayer', {'p': context.prayer(next.prayer)}),
            style: TextStyle(
              color: AppColors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('home_adhan_at', {'t': context.time(next.time)}),
            style: TextStyle(color: AppColors.onColorSoft, fontSize: 19),
          ),
          const SizedBox(height: 10),
          if (AppScope.of(context).clockStyle == 'hourglass')
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HourglassView(
                  key: const Key('home_hourglass'),
                  fraction: PrayerService.elapsedFraction(AppScope.of(context)),
                  height: 128,
                  sand: AppColors.accent,
                ),
                const SizedBox(width: 16),
                Column(
                  children: [
                    _Countdown(remaining: remaining, size: 38, spacing: 1.5),
                    Text(
                      context.tr('home_time_left'),
                      style: TextStyle(color: AppColors.white, fontSize: 16),
                    ),
                  ],
                ),
              ],
            )
          else ...[
            _Countdown(remaining: remaining, size: 46, spacing: 2),
            Text(
              context.tr('home_time_left'),
              style: TextStyle(color: AppColors.white, fontSize: 16),
            ),
          ],
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: deco,
      child: !hasBg
          ? content
          : ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: photo != null
                        ? Image.file(
                            photo,
                            key: ValueKey(photo.path),
                            fit: BoxFit.cover,
                            cacheWidth: 1080,
                            errorBuilder: (_, _, _) =>
                                ColoredBox(color: AppColors.primary),
                          )
                        : SceneView(scene!),
                  ),
                  // تعتيم خفيف من الجوّا حتى الكتابة تبين بوضوح
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: .05),
                            Colors.black.withValues(alpha: .45),
                            Colors.black.withValues(alpha: .72),
                          ],
                          stops: const [0, .45, 1],
                        ),
                      ),
                    ),
                  ),
                  DefaultTextStyle.merge(
                    style: const TextStyle(
                      shadows: [
                        Shadow(color: Color(0xAA000000), blurRadius: 6),
                      ],
                    ),
                    child: content,
                  ),
                ],
              ),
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
              _row(context, p, today.times[p]!, sameDay && next.prayer == p),
            // أحمد ٣١ ك١: «كبر شوية زر لي بالبطاقة مفهوم»: زر واضح بعرض
            // البطاقة بدل الكلمة الصغيرة، لأن مربع الرئيسية انشال
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              child: OutlinedButton.icon(
                key: const ValueKey('home_week_button'),
                onPressed: onTap,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  side: BorderSide(color: AppColors.primaryMid, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  Icons.calendar_month_rounded,
                  color: AppColors.primary,
                  size: 26,
                ),
                label: Text(
                  context.tr('home_week_times'),
                  style: TextStyle(
                    fontSize: 19,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, PrayerName p, DateTime t, bool highlight) {
    final small = !p.isPrayer;
    final row = Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: small ? 6 : 10),
      decoration: BoxDecoration(
        color: highlight ? AppColors.accentSoft : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // أحمد ١ ك٢ ٢٠٢٧ («هلال الفجر مو مستقيم ويه الظهر»): كل الأيقونات
          // بخانة وحدة بنفس العرض والوسط، حتى الأسماء تبدي من نفس الخط.
          // رسمة هلال الفجر بالخط مو بالوسط (مايلة ١٤ من ٢٤٠ لليسار)، فنعدلها.
          SizedBox(
            key: Key('prayer_icon_${p.key}'),
            width: 32,
            height: 32,
            child: Center(
              child: Transform.translate(
                offset: Offset(p == PrayerName.fajr ? 28 * 14 / 240 : 0, 0),
                child: Icon(
                  _icons[p],
                  color: small ? AppColors.textSoft : AppColors.primary,
                  size: small ? 22 : 28,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.prayer(p),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: small ? 18 : 22,
                fontWeight: FontWeight.w700,
                color: small ? AppColors.textSoft : AppColors.primary,
              ),
            ),
          ),
          // ١ ك٢ ٢٠٢٧ (فحص أصغر تلفون): الوقت بنظام ١٢ ساعة (AM/PM) كان يطلع
          // برّا الصف ٢٢ نقطة على عرض 320 باللغات اللاتينية. هسه يصغر بداله.
          // أحمد ١ ك٢ ٢٠٢٧ («الفجر بقياس يختلف»): «ص» أعرض من «م»، فكان جرس
          // الفجر يطلع بمكان غير عن باقي الأجراس. هسه مكان الوقت ثابت لكل
          // الصفوف، والوقت لازك بالجرس، والأجراس كلها بعمود واحد.
          Expanded(
            child: FittedBox(
              key: Key('prayer_time_${p.key}'),
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                context.time(t),
                maxLines: 1,
                style: TextStyle(
                  fontSize: small ? 18 : 23,
                  fontWeight: FontWeight.w700,
                  color: small ? AppColors.textSoft : AppColors.text,
                ),
              ),
            ),
          ),
          if (p.isPrayer) _bell(context, p) else const SizedBox(width: 48),
        ],
      ),
    );
    if (!p.isPrayer) return row;
    // أحمد ٢٧ ك١: الضغط على اسم الصلاة يفتح صوتها، بنفس صفحة
    // «صوت التنبيه لكل صلاة» (ما نكرر الإعدادات)
    return InkWell(
      key: Key('prayer_row_${p.key}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AlertSoundsScreen(prayer: p.key)),
      ),
      child: row,
    );
  }

  /// جرس يمّ وقت الصلاة: دكّة تخليها تدك بالصوت أو صامتة (إشعار بلا صوت)
  Widget _bell(BuildContext context, PrayerName p) {
    final s = AppScope.of(context);
    final muted = s.isPrayerMuted(p.key);
    return IconButton(
      key: Key('bell_${p.key}'),
      tooltip: context.tr(muted ? 'bell_muted_tip' : 'bell_on_tip', {
        'prayer': context.prayer(p),
      }),
      icon: Icon(
        muted
            ? Icons.notifications_off_outlined
            : Icons.notifications_active_rounded,
        color: muted ? AppColors.textSoft : AppColors.primary,
      ),
      onPressed: () async {
        HapticFeedback.selectionClick().catchError((_) {});
        await s.setPrayerMuted(p.key, !muted);
        if (!context.mounted) return;
        showSnack(
          context,
          context.tr(muted ? 'bell_now_on' : 'bell_now_muted', {
            'prayer': context.prayer(p),
          }),
        );
      },
    );
  }
}

/// دعاء اليوم: ٣ أدعية من القرآن، يقلّبها بالسحب، وتتغيّر كل يوم
class _DailyDuasCard extends StatefulWidget {
  const _DailyDuasCard({required this.date});
  final DateTime date;

  @override
  State<_DailyDuasCard> createState() => _DailyDuasCardState();
}

class _DailyDuasCardState extends State<_DailyDuasCard> {
  final _pager = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final refs = duasForDate(widget.date);
    return Column(
      children: [
        // الكارت ياخذ طول أطول دعاء حتى ما يقفز وهو يقلّب
        _PagerHeight(
          controller: _pager,
          onPage: (i) => setState(() => _index = i),
          children: [for (final r in refs) _DuaCard(ref: r)],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < refs.length; i++)
              GestureDetector(
                onTap: () => _pager.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                ),
                child: Container(
                  key: ValueKey('dua_dot_$i'),
                  width: i == _index ? 22 : 9,
                  height: 9,
                  margin: const EdgeInsets.fromLTRB(3, 6, 3, 2),
                  decoration: BoxDecoration(
                    color: i == _index
                        ? AppColors.primary
                        : AppColors.primaryMid.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// صفحات تتقلّب بالسحب وطولها حسب الصفحة الحالية
class _PagerHeight extends StatefulWidget {
  const _PagerHeight({
    required this.children,
    required this.controller,
    required this.onPage,
  });
  final List<Widget> children;
  final PageController controller;
  final ValueChanged<int> onPage;

  @override
  State<_PagerHeight> createState() => _PagerHeightState();
}

class _PagerHeightState extends State<_PagerHeight> {
  final _heights = <int, double>{};
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final h = _heights[_page] ?? 260;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: h,
      child: PageView(
        key: const ValueKey('daily_duas_pager'),
        controller: widget.controller,
        onPageChanged: (i) {
          setState(() => _page = i);
          widget.onPage(i);
        },
        children: [
          for (var i = 0; i < widget.children.length; i++)
            OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: _Measure(
                onSize: (size) {
                  if (_heights[i] != size.height) {
                    setState(() => _heights[i] = size.height);
                  }
                },
                child: widget.children[i],
              ),
            ),
        ],
      ),
    );
  }
}

class _Measure extends StatefulWidget {
  const _Measure({required this.onSize, required this.child});
  final ValueChanged<Size> onSize;
  final Widget child;

  @override
  State<_Measure> createState() => _MeasureState();
}

class _MeasureState extends State<_Measure> {
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final size = context.size;
      if (size != null) widget.onSize(size);
    });
    return widget.child;
  }
}

/// حديث اليوم: النص، ومصدره، ومعناه بالإنكليزي لما الواجهة مو عربية
class _DailyHadithCard extends StatelessWidget {
  const _DailyHadithCard({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final h = hadithOfDay(date);
    final source = context.isAr ? h.source : h.sourceEn;
    return Card(
      key: const ValueKey('daily_hadith_card'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '«${h.text}»',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 22,
                height: 1.9,
                color: AppColors.text,
              ),
            ),
            if (!context.isAr) ...[
              const SizedBox(height: 6),
              Text(
                h.meaningEn,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.textSoft),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              source,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.primaryMid),
            ),
            const Divider(height: 20),
            Builder(
              builder: (btnCtx) => TextButton.icon(
                onPressed: () =>
                    ShareService.shareText(btnCtx, h.text, reference: h.source),
                icon: Icon(Icons.share, color: AppColors.primary),
                label: Text(
                  context.tr('home_share'),
                  style: TextStyle(
                    fontSize: 18,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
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

class _DuaCard extends StatelessWidget {
  const _DuaCard({required this.ref});
  final QuranRef ref;

  @override
  Widget build(BuildContext context) {
    final text = QuranService.versesText(ref.surah, ref.from, ref.to);
    final reference = ref.label(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppTheme.qt(text),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.quranFont,
                fontFamilyFallback: AppTheme.quranFallback,
                fontSize: 24,
                height: 2.0,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              reference,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.primaryMid),
            ),
            const Divider(height: 20),
            // Wrap: بلغات كلماتها طويلة الزرين ينزلون سطرين بدل ما يطلعون برا
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                Builder(
                  builder: (btnCtx) => TextButton.icon(
                    onPressed: () => ShareService.shareText(
                      btnCtx,
                      text,
                      reference: reference,
                    ),
                    icon: Icon(Icons.share, color: AppColors.primary),
                    label: Text(
                      context.tr('home_share'),
                      style: TextStyle(
                        fontSize: 18,
                        color: AppColors.primary,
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
                    if (context.mounted) {
                      showSnack(context, context.tr('home_dua_copied'));
                    }
                  },
                  icon: Icon(Icons.copy, color: AppColors.primary),
                  label: Text(
                    context.tr('home_copy'),
                    style: TextStyle(
                      fontSize: 18,
                      color: AppColors.primary,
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

/// بطاقة «إنجاز اليوم» بالرئيسية: النسبة وكلمة تشجيع، والدكّة تفتح التفاصيل
class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final d = DaySummary.of(s);
    // كل جزء بأيقونته، وعلامة صح صغيرة إذا خلص
    Widget part(IconData icon, String text, bool done) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.primaryMid),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: const TextStyle(fontSize: 14))),
        if (done) ...[
          const SizedBox(width: 3),
          Icon(Icons.check_circle_rounded, size: 16, color: AppColors.primary),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          key: const ValueKey('home_today'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                TodayRing(percent: d.percent, size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('today_title'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          part(
                            Icons.mosque_rounded,
                            context.tr('today_count', {
                              'done': context.num(d.prayed.length),
                              'total': context.num(kDayPrayers.length),
                            }),
                            d.prayed.length == kDayPrayers.length,
                          ),
                          part(
                            Icons.wb_sunny_rounded,
                            context.tr('today_count', {
                              'done': context.num(d.adhkarFull),
                              'total': context.num(d.adhkar.length),
                            }),
                            d.adhkar.isNotEmpty &&
                                d.adhkarFull == d.adhkar.length,
                          ),
                          // هدف القراءة اليوم (صار هنا بس، مو بشريط المصحف)
                          part(
                            Icons.menu_book_rounded,
                            context.tr('today_read_goal', {
                              'n': context.num(d.quranSecs ~/ 60),
                              'g': context.num(d.quranGoalSecs ~/ 60),
                            }),
                            d.quranDone,
                          ),
                          // هدف الترتيل اليوم (كان دائرة بشريط الترتيل)
                          Builder(
                            builder: (context) {
                              final done = s.tarteel
                                  .dayOf(DateTime.now())
                                  .pages;
                              final goal = s.tarteel.goalPages;
                              return KeyedSubtree(
                                key: const ValueKey('today_tarteel'),
                                child: part(
                                  Icons.record_voice_over_rounded,
                                  context.tr('today_tarteel_goal', {
                                    'n': context.num(done),
                                    'g': context.num(goal),
                                  }),
                                  goal > 0 && done >= goal,
                                ),
                              );
                            },
                          ),
                          part(
                            Icons.blur_circular_rounded,
                            context.num(d.dhikr),
                            d.dhikr >= kDayDhikrGoal,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RamadanBanner extends StatelessWidget {
  const _RamadanBanner({required this.now, required this.onTap});
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final today = DateTime(now.year, now.month, now.day);
    final start = Fasting.ramadanSeason(today, s.hijriOffset)!;
    final inRamadan = !today.isBefore(start);
    final times = PrayerService.forDate(today, s).times;
    final fajr = times[PrayerName.fajr]!;
    final maghrib = times[PrayerName.maghrib]!;
    final imsak = fajr.subtract(Duration(minutes: s.imsakMinutes));
    final suhoor = fajr.subtract(Duration(minutes: s.suhoorMinutes));
    final h = Fasting.hijri(today, s.hijriOffset);
    final title = inRamadan
        ? context.tr('ramadan_day', {'n': context.num(h?.hDay ?? 1)})
        : context.tr('ramadan_in_days', {
            'n': context.num(start.difference(today).inDays),
          });
    final target = now.isBefore(imsak)
        ? imsak
        : now.isBefore(maghrib)
        ? maghrib
        : null;
    Widget box(String k, DateTime t) => Expanded(
      child: Column(
        children: [
          Text(
            context.tr(k),
            style: TextStyle(color: AppColors.onColorSoft, fontSize: 14),
          ),
          Text(
            context.time(t),
            style: TextStyle(
              color: AppColors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Material(
        key: const Key('home_ramadan'),
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: AppDeco.colored(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.nights_stay_rounded, color: AppColors.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      context.tr('ramadan_kareem'),
                      style: TextStyle(color: AppColors.accent, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    box('suhoor_time', suhoor),
                    box('imsak_time', imsak),
                    box('iftar_time', maghrib),
                  ],
                ),
                if (inRamadan && target != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        context.tr(
                          target == imsak ? 'left_to_imsak' : 'left_to_iftar',
                        ),
                        style: TextStyle(color: AppColors.white, fontSize: 15),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Arabic.countdown(
                          target.difference(now),
                          arabicDigits: context.isAr,
                        ),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
