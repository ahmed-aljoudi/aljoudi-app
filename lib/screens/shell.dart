import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/adhkar_data.dart';
import '../data/fasting_data.dart';
import '../l10n/strings.dart';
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
import 'qibla_screen.dart';
import 'settings_screen.dart' show pickOption;
import 'quran/surah_list_screen.dart';
import 'tasbeeh_screen.dart';

/// الهيكل الرئيسي: شريط سفلي بخمس أقسام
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
      final cat = kAdhkar.where((c) => c.id == id);
      if (cat.isNotEmpty) {
        page = AdhkarListScreen(category: cat.first);
      } else {
        setState(() => _index = 2);
      }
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
      _lastScheduleKey = '';
      _onSettingsChanged();
      _checkTravel();
    }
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

  /// إذا نزل تحديث بـ Google Play نعرض سطر صغير يا زر "حدّث" (اختياري).
  /// التحديث ينزل بالخلفية وهو يستعمل التطبيق، وبعدين يثبّته بضغطة.
  Future<void> _maybeCheckUpdate(SettingsService s) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (!s.shouldCheckUpdate) return;
    try {
      await s.markUpdateChecked();
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable ||
          !info.flexibleUpdateAllowed ||
          !mounted) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      final readyText = context.tr('update_ready');
      final installText = context.tr('update_install');
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 12),
          content: Text(context.tr('update_available')),
          action: SnackBarAction(
            label: context.tr('update_now'),
            onPressed: () async {
              try {
                final r = await InAppUpdate.startFlexibleUpdate();
                if (r != AppUpdateResult.success) return;
                messenger.showSnackBar(
                  SnackBar(
                    duration: const Duration(seconds: 30),
                    content: Text(readyText),
                    action: SnackBarAction(
                      label: installText,
                      onPressed: InAppUpdate.completeFlexibleUpdate,
                    ),
                  ),
                );
              } catch (_) {}
            },
          ),
        ),
      );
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
    _checkTravel();
    _maybeAskReview(s);
    _maybeCheckUpdate(s);
    final launch = NotificationService.launchPayload;
    if (launch != null) {
      NotificationService.launchPayload = null;
      _openFromNotification(launch);
    }
    if (s.onboardingDone) return;
    await s.setOnboardingDone();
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
      const AdhkarMenuScreen(),
      const ListenScreen(),
      QiblaScreen(active: _index == 4),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBar(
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
                icon: const Icon(Icons.wb_twilight_rounded),
                label: context.tr('tab_adhkar'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.headphones_rounded),
                label: context.tr('tab_listen'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.explore_rounded),
                label: context.tr('tab_qibla'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
