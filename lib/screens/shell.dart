import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/adhkar_data.dart';
import '../data/fasting_data.dart';
import 'qibla_screen.dart';
import '../l10n/strings.dart';
import '../models/city.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/player_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/mini_player.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:in_app_review/in_app_review.dart';
import '../services/quran_service.dart';
import '../services/widget_service.dart';
import 'quran/khatma_screen.dart';
import 'hadith/hadith_screens.dart';
import 'quran/quran_reader_screen.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'settings/location_screen.dart';
import 'adhkar/adhkar_list_screen.dart';
import 'adhkar/adhkar_menu_screen.dart';
import 'audio/listen_screen.dart';
import 'fasting/fasting_screen.dart';
import 'fasting/ramadan_screen.dart';
import 'home_screen.dart';
import 'prayer_times_screen.dart';
import 'settings_screen.dart' show pickOption;
import 'quran/surah_list_screen.dart';
import 'tasbeeh_screen.dart';
import 'tarteel/tarteel_home_screen.dart';

/// الهيكل الرئيسي: شريط سفلي بخمس أقسام
/// أرقام الأقسام بالشريط تحت (مكان واحد حتى ما تتلخبط)
abstract final class Tabs {
  static const home = 0;
  static const quran = 1;
  static const tarteel = 2;
  static const adhkar = 3;
  static const listen = 4;
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _index = 0;
  SettingsService? _settings;
  String _lastScheduleKey = '';
  StreamSubscription<String>? _tapSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstRun());
    _tapSub = NotificationService.taps.stream.listen(_openFromNotification);
  }

  /// لما المستخدم يضغط على تنبيه نفتح القسم المناسب
  void _openFromNotification(String payload) {
    if (!mounted) return;
    Widget? page;
    if (payload.startsWith('adhkar:')) {
      final id = payload.substring(7);
      final cat = adhkarById(id);
      if (cat != null) {
        page = AdhkarListScreen(category: cat);
      } else {
        setState(() => _index = Tabs.adhkar);
      }
    } else if (payload == 'lock:quran') {
      final s = AppScope.read(context);
      page = QuranReaderScreen(
        initialPage: s.lastQuranPage > 0 ? s.lastQuranPage : 1,
      );
    } else if (payload == 'lock:qibla') {
      page = const QiblaScreen();
    } else if (payload == 'lock:adhkar') {
      setState(() => _index = Tabs.adhkar);
    } else if (payload == 'lock:listen') {
      setState(() => _index = Tabs.listen);
    } else if (payload == 'lock:listen_play') {
      // من مربع شاشة القفل والتطبيق كان مسكّر: يفتح «صوت فقط» ويكمل منه
      setState(() => _index = Tabs.listen);
      unawaited(
        PlayerService.resumeAudioOnly().then((ok) {
          if (ok || !mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const ListenSectionScreen(mode: 'audio'),
            ),
          );
        }),
      );
    } else if (payload == 'prayers') {
      page = const PrayerTimesScreen();
    } else if (payload == 'fasting') {
      final s = AppScope.read(context);
      page = Fasting.isRamadan(DateTime.now(), s.hijriOffset)
          ? const RamadanScreen()
          : const FastingScreen();
    } else if (payload == 'dhikr') {
      page = const TasbeehScreen();
    } else if (payload == 'salawat') {
      page = const TasbeehScreen(initialKey: 'salawat');
    } else if (payload == 'hadith') {
      page = const HadithHomeScreen();
    } else if (payload == 'tarteel') {
      setState(() => _index = Tabs.tarteel);
    } else if (payload == 'kahf') {
      page = QuranReaderScreen(initialPage: QuranService.firstPageOf(18));
    } else if (payload == 'khatma') {
      final nav = Navigator.of(context);
      page = KhatmaScreen(
        onOpen: (p) => nav.push(
          MaterialPageRoute(builder: (_) => QuranReaderScreen(initialPage: p)),
        ),
      );
    } else {
      setState(() => _index = 0);
    }
    if (page != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page!));
    }
  }

  /// زر سريع من شاشة القفل: المصحف، السبحة، القبلة، الأذكار
  Future<void> _openFromLock() async {
    final s = _settings ?? AppScope.read(context);
    final v = await s.takeLockOpen();
    if (v == null || !mounted) return;
    _openFromNotification(v == 'tasbeeh' ? 'dhikr' : 'lock:$v');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    if (_settings != s) {
      _settings?.removeListener(_onSettingsChanged);
      _settings = s;
      s.addListener(_onSettingsChanged);
      PlayerService.onAyahHeard = s.setLastHeard;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings?.removeListener(_onSettingsChanged);
    _tapSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // كل ما يرجع المستخدم للتطبيق نجدد التنبيهات للأيام الجاية
    if (state == AppLifecycleState.resumed && _settings != null) {
      _openFromLock();
      _lastScheduleKey = '';
      _settings!.reloadTasbeehFromLock();
      _onSettingsChanged();
      _autoLocate();
      _maybeCheckUpdate(_settings!);
    }
  }

  /// المكان التلقائي (اختياري): إذا تحرّك لمدينة أو دولة ثانية تتحدث
  /// المواقيت والقبلة وحدها، ويطلع سطر صغير يقول المكان الجديد.
  /// بس لما التطبيق ينفتح أو يرجعله (ما نستعمل الموقع بالخلفية)،
  /// ومرة كل ١٥ دقيقة بالأكثر. إذا مطفي نرجع للتنبيه القديم عن السفر.
  DateTime? _lastAuto;
  Future<void> _autoLocate() async {
    final s = _settings;
    if (s == null) return;
    if (!s.autoLocation) {
      await _checkTravel();
      return;
    }
    final now = DateTime.now();
    if (_lastAuto != null && now.difference(_lastAuto!).inMinutes < 15) {
      return;
    }
    _lastAuto = now;
    final place = await LocationService.autoPlace(
      s.city,
      nameAr: Strings.get('ar', 'my_location'),
      nameEn: Strings.get('en', 'my_location'),
    );
    if (place == null || !mounted) return;
    await s.applyAutoPlace(place);
    if (!mounted) return;
    showSnack(
      context,
      context.tr('auto_loc_changed', {'name': s.city.localName(context.lang)}),
    );
  }

  /// أول ما ينزّل التطبيق: أول شي يختار مكانه، تلقائي حسب وين هو أو يدوي
  Future<void> _askLocationFirst() async {
    final s = AppScope.read(context);
    final auto = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.place_rounded, color: AppColors.accent, size: 44),
        title: Text(ctx.tr('loc_first_title'), textAlign: TextAlign.center),
        content: Text(ctx.tr('loc_first_body'), textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            key: const Key('loc_first_manual'),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('loc_first_manual')),
          ),
          FilledButton(
            key: const Key('loc_first_auto'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('loc_first_auto')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (auto == true) {
      // الشرح صار بهاي النافذة نفسها قبل ما الجهاز يطلب الإذن
      await s.setLocationExplained();
      final r = await LocationService.fromDevice(
        nameAr: Strings.get('ar', 'my_location'),
        nameEn: Strings.get('en', 'my_location'),
      );
      if (!mounted) return;
      final p = r.place;
      if (p != null) {
        final known = LocationService.nearestKnownCity(p.lat, p.lng);
        await s.applyAutoPlace(known != null ? kCities[known] : p);
        await s.setAutoLocation(true);
        _lastAuto = DateTime.now();
        if (mounted) {
          showSnack(
            context,
            context.tr('place_set', {'name': s.city.localName(context.lang)}),
          );
        }
        return;
      }
      showSnack(context, context.tr('loc_first_failed'));
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const LocationScreen()));
  }

  /// طلب التقييم من نافذة جوجل نفسها، بعد ٥ أيام استعمال، ومرة وحدة بس
  Future<void> _maybeAskReview(SettingsService s) async {
    try {
      await s.markUsedToday();
      if (!s.shouldAskReview) return;
      final r = InAppReview.instance;
      if (await r.isAvailable()) {
        await Future<void>.delayed(const Duration(seconds: 20));
        if (!mounted) return;
        await r.requestReview();
      }
      await s.setReviewAsked();
    } catch (_) {}
  }

  /// تحديث إجباري (أحمد ٢٦ ك١: «تحديث اجباري»): إذا نزل تحديث بـ Google
  /// Play تطلع شاشة Google الكاملة للتحديث، والتطبيق ينتظر لحد ما يتحدث.
  /// أندرويد ما يسمح بتثبيت صامت، فهذا أقرب شي. إذا التطبيق مو منزّل من
  /// المتجر ما يطلع شي.
  Future<void> _maybeCheckUpdate(SettingsService s) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (!s.shouldCheckUpdate) return;
    try {
      await s.markUpdateChecked();
      final info = await InAppUpdate.checkForUpdate();
      if (!mounted) return;
      // تحديث قديم نزل بالطريقة السابقة وما انثبت: نثبّته
      if (info.installStatus == InstallStatus.downloaded) {
        await InAppUpdate.completeFlexibleUpdate();
        return;
      }
      if (info.updateAvailability ==
              UpdateAvailability.developerTriggeredUpdateInProgress ||
          (info.updateAvailability == UpdateAvailability.updateAvailable &&
              info.immediateUpdateAllowed)) {
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (_) {
      // مو منزّل من المتجر أو ماكو Google Play: ما نسوي شي
    }
  }

  bool _travelWarned = false;

  /// إذا ساعة الجهاز صارت على منطقة زمنية غير منطقة المكان المختار
  /// (يعني سافر)، ننبهه حتى يحدّث مكانه وتبقى مواقيت الأذان صحيحة
  Future<void> _checkTravel() async {
    if (_travelWarned || _settings == null) return;
    try {
      final device = (await FlutterTimezone.getLocalTimezone()).identifier;
      final place = _settings!.city.timeZone;
      if (device == place) return;
      final now = DateTime.now().toUtc();
      final a = tz.TZDateTime.from(now, tz.getLocation(device)).timeZoneOffset;
      final b = tz.TZDateTime.from(now, tz.getLocation(place)).timeZoneOffset;
      if (a == b || !mounted) return;
      _travelWarned = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 12),
          content: Text(context.tr('travel_detected')),
          action: SnackBarAction(
            label: context.tr('travel_update'),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const LocationScreen())),
          ),
        ),
      );
    } catch (_) {}
  }

  /// مرة وحدة بس: إذا التوقيت الدقيق مو مسموح، نشرح ونفتح صفحة السماح
  /// حتى ينطلق الأذان بدقيقته. إذا رفض ما نعيد السؤال (يبقى بصفحة «تأكّد من وصول الأذان»).
  Future<void> _maybeAskExact(SettingsService s) async {
    if (defaultTargetPlatform != TargetPlatform.android || s.exactAsked) return;
    try {
      final st = await NotificationService.status();
      if (!st.$1 || st.$2 || !mounted) return;
      await s.setExactAsked();
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(Icons.alarm, color: AppColors.accent),
          title: Text(ctx.tr('rel_exact')),
          content: Text(ctx.tr('rel_exact_hint')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('allow')),
            ),
          ],
        ),
      );
      if (ok == true) {
        await NotificationService.requestExact();
        await NotificationService.reschedule(s);
      }
    } catch (_) {}
  }

  /// نعيد جدولة التنبيهات بس إذا تغيّر شي يأثر عليها
  void _onSettingsChanged() {
    final s = _settings!;
    final key = '${s.notificationKey}|${DateTime.now().day}';
    if (key == _lastScheduleKey) return;
    _lastScheduleKey = key;
    NotificationService.reschedule(s);
    WidgetService.update(s);
  }

  Future<void> _firstRun() async {
    final s = AppScope.read(context);
    _onSettingsChanged();
    if (s.onboardingDone) _autoLocate();
    _maybeAskReview(s);
    _maybeCheckUpdate(s);
    if (s.onboardingDone) _maybeAskExact(s);
    _openFromLock();
    final launch = NotificationService.launchPayload;
    if (launch != null) {
      NotificationService.launchPayload = null;
      _openFromNotification(launch);
    }
    if (s.onboardingDone) return;
    await s.setOnboardingDone();
    if (!mounted) return;
    await _askLocationFirst();
    if (!mounted) return;
    final allow = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.notifications_active,
          color: AppColors.accent,
          size: 44,
        ),
        title: Text(ctx.tr('welcome_title'), textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ctx.tr('welcome_body'), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            // اختيار اللغة من أول مرة (اختياري)
            TextButton.icon(
              icon: const Icon(Icons.language),
              label: Text(
                ctx.tr('welcome_language', {
                  'name': kLanguages
                      .firstWhere(
                        (l) => l.code == AppScope.of(ctx).language,
                        orElse: () => kLanguages.first,
                      )
                      .nativeName,
                }),
              ),
              onPressed: () async {
                final st = AppScope.read(ctx);
                final i = await pickOption(ctx, ctx.tr('st_language'), [
                  for (final l in kLanguages) l.nativeName,
                ], kLanguages.indexWhere((l) => l.code == st.language));
                if (i != null) await st.setLanguage(kLanguages[i].code);
              },
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('welcome_later')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('st_allow_notifs')),
          ),
        ],
      ),
    );
    if (allow == true) {
      final ok = await NotificationService.requestPermissions();
      _lastScheduleKey = '';
      _onSettingsChanged();
      if (mounted) {
        showSnack(context, context.tr(ok ? 'st_notifs_on' : 'st_notifs_off'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenTab: (i) => setState(() => _index = i)),
      const SurahListScreen(),
      const TarteelHomeScreen(),
      const AdhkarMenuScreen(),
      const ListenScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          // خمس تبويبات بعرض الشاشة: مع الخط الكبير جدًا تنكسر الكلمة
          // («الرئيسيـ/ة»)، فنحدّ تكبير اسم التبويب فقط
          // ١.١٥.١: withClampedTextScaling ياخذ MediaQuery الشريط نفسه؛ قبل جان
          // ياخذ مال الشاشة كلها فيرجع فراغ شريط الحالة فوق الأيقونات
          // (أحمد: «ليش هل عرض الشريط»)
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_rounded),
                  label: context.tr('tab_home'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.menu_book_rounded),
                  label: context.tr('tab_quran'),
                ),
                NavigationDestination(
                  key: const ValueKey('tab_tarteel'),
                  icon: const Icon(Icons.record_voice_over_rounded),
                  label: context.tr('tarteel_section'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.wb_twilight_rounded),
                  label: context.tr('tab_adhkar'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.headphones_rounded),
                  label: context.tr('tab_listen'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
