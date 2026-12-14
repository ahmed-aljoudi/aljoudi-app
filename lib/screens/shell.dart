import 'package:material_ui/material_ui.dart';

import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'adhkar/adhkar_menu_screen.dart';
import 'home_screen.dart';
import 'qibla_screen.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstRun());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    if (_settings != s) {
      _settings?.removeListener(_onSettingsChanged);
      _settings = s;
      s.addListener(_onSettingsChanged);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings?.removeListener(_onSettingsChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // كل ما يرجع المستخدم للتطبيق نجدد التنبيهات للأيام الجاية
    if (state == AppLifecycleState.resumed && _settings != null) {
      _lastScheduleKey = '';
      _onSettingsChanged();
    }
  }

  /// نعيد جدولة التنبيهات بس إذا تغيّر شي يأثر عليها
  void _onSettingsChanged() {
    final s = _settings!;
    final key = [
      s.cityIndex,
      s.methodKey,
      s.hanafiAsr,
      s.offsets.toString(),
      s.notifyBefore,
      s.notifyAtAdhan,
      s.minutesBefore,
      DateTime.now().day,
    ].join('|');
    if (key == _lastScheduleKey) return;
    _lastScheduleKey = key;
    NotificationService.reschedule(s);
  }

  Future<void> _firstRun() async {
    final s = AppScope.read(context);
    _onSettingsChanged();
    if (s.onboardingDone) return;
    await s.setOnboardingDone();
    if (!mounted) return;
    final allow = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.notifications_active,
          color: AppColors.gold,
          size: 44,
        ),
        title: const Text('أهلاً بك في الجودي', textAlign: TextAlign.center),
        content: const Text(
          'حتى نذكّرك بالصلاة قبل الأذان بـ ١٠ دقائق ووقت الأذان، نحتاج إذن التنبيهات.\n\nتگدر تغيّر هذا بأي وقت من الإعدادات.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('مو هسه'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('اسمح بالتنبيهات'),
          ),
        ],
      ),
    );
    if (allow == true) {
      final ok = await NotificationService.requestPermissions();
      _lastScheduleKey = '';
      _onSettingsChanged();
      if (mounted) {
        showSnack(
          context,
          ok
              ? 'تم تفعيل تنبيهات الصلاة ✅'
              : 'ما انسمح بالتنبيهات. تگدر تفعّلها من إعدادات الجهاز',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenTab: (i) => setState(() => _index = i)),
      const SurahListScreen(),
      const AdhkarMenuScreen(),
      const TasbeehScreen(),
      QiblaScreen(active: _index == 4),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_rounded),
            label: 'القرآن',
          ),
          NavigationDestination(
            icon: Icon(Icons.wb_twilight_rounded),
            label: 'الأذكار',
          ),
          NavigationDestination(
            icon: Icon(Icons.radio_button_checked),
            label: 'المسبحة',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_rounded),
            label: 'القبلة',
          ),
        ],
      ),
    );
  }
}
