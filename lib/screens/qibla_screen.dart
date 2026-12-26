import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../l10n/strings.dart';
import '../services/a11y_voice.dart';
import '../services/compass_math.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../services/share_service.dart';
import '../widgets/common.dart';
import '../widgets/qibla_extras.dart';
import '../widgets/app_bar.dart';
import '../widgets/mini_player.dart';

/// اتجاه القبلة بالبوصلة.
/// الاتجاه ينحسب من إحداثيات المدينة المختارة بالإعدادات (من الشمال الحقيقي)،
/// فما يحتاج إذن الموقع (GPS) ولا إنترنت.
///
/// حساس الأندرويد يعطي الاتجاه من الشمال المغناطيسي، فنضيفله الانحراف
/// المغناطيسي للمدينة حتى يصير من الشمال الحقيقي مثل القبلة.
/// الآيفون يعطي الشمال الحقيقي مباشرة.
/// ونراقب شدة المجال المغناطيسي حتى ننبّه إذا أكو تشويش (حديد، سماعات...).
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key, this.active = true, this.initialTab = 0});
  final bool active;

  /// التبويب اللي يفتح أول: 0 البوصلة، 1 الخريطة، 2 الشمس والقمر
  final int initialTab;

  /// للاختبارات وتوليد صور المتجر فقط: مصدر بوصلة وهمي.
  @visibleForTesting
  static Stream<CompassEvent>? debugEvents;

  /// للاختبارات فقط: شدة المجال المغناطيسي (µT).
  @visibleForTesting
  static Stream<double>? debugField;

  /// للاختبارات فقط: ميلان الموبايل عن الوضع المسطح (درجات).
  @visibleForTesting
  static Stream<double>? debugTilt;

  /// للاختبارات فقط: وقت ثابت لحساب مكان الشمس.
  @visibleForTesting
  static DateTime? debugNow;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  final List<StreamSubscription<dynamic>> _subs = [];
  final _smoother = HeadingSmoother();
  double?
  _sensorHeading; // قراءة الحساس الخام (بعد الانحراف، قبل التصحيح اليدوي)
  double? _accuracy;
  double? _field; // µT
  double? _tilt; // درجات
  bool _noSensor = false;
  DateTime _lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _pending;

  // الانحراف المغناطيسي وشدة المجال المتوقعة للمدينة الحالية
  String? _forCity;
  double _decl = 0;
  double _expectedField = 50;

  bool _wasAligned = false;

  bool get _magneticPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(QiblaScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && _subs.isEmpty) _start();
    if (!widget.active) _stop();
  }

  void _start() {
    final debug = QiblaScreen.debugEvents;
    if (kIsWeb && debug == null) {
      setState(() => _noSensor = true);
      return;
    }
    final events = debug ?? FlutterCompass.events;
    if (events == null) {
      setState(() => _noSensor = true);
      return;
    }
    _subs.add(
      events.listen(
        (e) {
          if (!mounted) return;
          final h = e.heading;
          if (h == null) {
            setState(() => _noSensor = true);
            return;
          }
          final corrected = _magneticPlatform
              ? CompassMath.trueFromMagnetic(h, _decl)
              : CompassMath.norm360(h);
          _sensorHeading = _smoother.add(corrected);
          _accuracy = e.accuracy;
          _noSensor = false;
          _refresh();
        },
        onError: (_) {
          if (mounted) setState(() => _noSensor = true);
        },
      ),
    );

    // شدة المجال والميلان: للتنبيه فقط، وإذا ما اشتغلت ما تأثر على البوصلة
    final usingDebug = debug != null;
    final field = usingDebug
        ? QiblaScreen.debugField
        : _safe(
            () => magnetometerEventStream(
              samplingPeriod: SensorInterval.uiInterval,
            ).map((m) => math.sqrt(m.x * m.x + m.y * m.y + m.z * m.z)),
          );
    final tilt = usingDebug
        ? QiblaScreen.debugTilt
        : _safe(
            () =>
                accelerometerEventStream(
                  samplingPeriod: SensorInterval.uiInterval,
                ).map((a) {
                  final g = math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z);
                  if (g < 1) return 0.0;
                  return math.acos((a.z.abs() / g).clamp(0.0, 1.0)) *
                      180 /
                      math.pi;
                }),
          );
    if (field != null) {
      _subs.add(
        field.listen((f) {
          final prev = _field;
          _field = prev == null ? f : prev + 0.2 * (f - prev);
          _refresh();
        }, onError: (_) {}),
      );
    }
    if (tilt != null) {
      _subs.add(
        tilt.listen((t) {
          final prev = _tilt;
          _tilt = prev == null ? t : prev + 0.3 * (t - prev);
          _refresh();
        }, onError: (_) {}),
      );
    }
  }

  Stream<double>? _safe(Stream<double> Function() make) {
    try {
      return make();
    } catch (_) {
      return null;
    }
  }

  /// نرسم ٢٠ مرة بالثانية كحد أعلى، حتى ما نتعب البطارية.
  void _refresh() {
    if (!mounted || _pending != null) return;
    final wait = 50 - DateTime.now().difference(_lastFrame).inMilliseconds;
    if (wait <= 0) {
      _lastFrame = DateTime.now();
      setState(() {});
      return;
    }
    _pending = Timer(Duration(milliseconds: wait), () {
      _pending = null;
      if (!mounted) return;
      _lastFrame = DateTime.now();
      setState(() {});
    });
  }

  void _stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _pending?.cancel();
    _pending = null;
    _smoother.reset();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _updateCity(SettingsService s) {
    final key = '${s.city.lat},${s.city.lng}';
    if (_forCity == key) return;
    _forCity = key;
    _decl = CompassMath.declination(s.city.lat, s.city.lng);
    _expectedField = CompassMath.expectedFieldUt(s.city.lat, s.city.lng);
    _smoother.reset();
  }

  String _deg(BuildContext context, double v, {bool signed = false}) {
    final r = v.round();
    final txt = signed && r > 0 ? '+$r' : '$r';
    return context.num(txt);
  }

  Future<void> _showCalibration() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Transform.rotate(
          angle: math.pi / 2,
          child: Icon(Icons.all_inclusive, size: 48, color: AppColors.accent),
        ),
        title: Text(ctx.tr('qibla_calibrate_title')),
        content: SingleChildScrollView(
          child: Text(
            ctx.tr('qibla_calibrate_steps'),
            style: const TextStyle(fontSize: 17, height: 1.7),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('qibla_cancel')),
          ),
        ],
      ),
    );
  }

  /// يثبّت تصحيح يدوي بحيث اتجاه الموبايل الحالي يصير [target].
  Future<void> _setOffsetTo(
    SettingsService s, {
    required String title,
    required String message,
    required double Function() target,
  }) async {
    final ok = await confirmAction(
      context,
      title: title,
      message: message,
      confirmLabel: context.tr('qibla_set'),
      cancelLabel: context.tr('qibla_cancel'),
      danger: false,
    );
    if (!ok || !mounted) return;
    final raw = _sensorHeading;
    if (raw == null) return;
    await s.setQiblaOffset(CompassMath.diff180(target(), raw));
    if (!mounted) return;
    showSnack(
      context,
      context.tr('qibla_offset_saved', {
        'deg': _deg(context, s.qiblaOffset, signed: true),
      }),
    );
  }

  Future<void> _clearOffset(SettingsService s) async {
    final ok = await confirmAction(
      context,
      title: context.tr('qibla_offset_clear_title'),
      message: context.tr('qibla_offset_clear_msg'),
    );
    if (!ok || !mounted) return;
    await s.setQiblaOffset(0);
    if (mounted) showSnack(context, context.tr('qibla_offset_cleared'));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    _updateCity(s);
    final qibla = PrayerService.qiblaFor(s.city);
    final offset = s.qiblaOffset;
    final raw = _sensorHeading;
    final heading = raw == null ? 0.0 : CompassMath.norm360(raw + offset);
    // الفرق بين اتجاه الموبايل واتجاه القبلة
    final diff = CompassMath.diff180(qibla, heading);
    final aligned = raw != null && diff.abs() < 4;
    if (aligned && !_wasAligned && s.qiblaVibrate && widget.active) {
      HapticFeedback.mediumImpact();
    }
    _wasAligned = aligned;
    // قارئ الشاشة يقول الاتجاه إذا تغيّر (كل ثانيتين بالأكثر، إذا شغّله بنفسه)
    if (widget.active && raw != null && !_noSensor) {
      final say = context.tr(
        aligned
            ? 'qibla_aligned'
            : diff > 0
            ? 'qibla_turn_right'
            : 'qibla_turn_left',
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          A11yVoice.say(
            context,
            say,
            every: const Duration(seconds: 2),
            onlyChange: true,
          );
        }
      });
    }
    final style = DialStyle.of(s.qiblaStyle);
    final size = (MediaQuery.of(context).size.width * 0.8).clamp(240.0, 360.0);
    final cityName = s.city.localName(context.lang);

    final f = _field;
    final interference =
        raw != null &&
        f != null &&
        !CompassMath.fieldLooksNormal(f, _expectedField);
    final lowAccuracy = raw != null && _accuracy != null && _accuracy! > 30;
    final tilted = raw != null && _tilt != null && _tilt! > 30 && _tilt! < 70;
    final warnings = <String>[
      if (interference) 'qibla_interference',
      if (!interference && lowAccuracy) 'qibla_low_accuracy',
      if (tilted) 'qibla_tilt',
    ];

    final now = QiblaScreen.debugNow ?? DateTime.now();
    final sun = CompassMath.sun(now, s.city.lat, s.city.lng);
    final sunUp = sun.altitude > 5;

    final compass = ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        QiblaInfoRow(active: widget.active),
        const SizedBox(height: 10),
        Card(
          color: aligned ? kQiblaOk : AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  context.tr(
                    _noSensor
                        ? 'qibla_no_sensor'
                        : aligned
                        ? 'qibla_aligned'
                        : (raw == null
                              ? 'qibla_starting'
                              : diff > 0
                              ? 'qibla_turn_right'
                              : 'qibla_turn_left'),
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: aligned ? AppColors.accent : AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr('qibla_bearing', {
                    'city': cityName,
                    'deg': _deg(context, qibla),
                  }),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    color: aligned ? AppColors.white : AppColors.textSoft,
                  ),
                ),
                if (raw != null)
                  Text(
                    context.tr('qibla_your_heading', {
                      'deg': _deg(context, heading),
                    }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      color: aligned ? AppColors.white : AppColors.textSoft,
                    ),
                  ),
                if (offset != 0)
                  Text(
                    context.tr('qibla_offset_on', {
                      'deg': _deg(context, offset, signed: true),
                    }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: aligned ? AppColors.accent : AppColors.danger,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (warnings.isNotEmpty) ...[
          const SizedBox(height: 10),
          Card(
            color: AppColors.danger.withValues(alpha: 0.10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final w in warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.tr(w),
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.5,
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: _showCalibration,
                      icon: const Icon(Icons.all_inclusive),
                      label: Text(context.tr('qibla_calibrate')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: aligned
                  ? [
                      BoxShadow(
                        color: kQiblaOk.withValues(alpha: 0.45),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ]
                  : const [],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // قرص البوصلة يدور عكس اتجاه الموبايل
                Transform.rotate(
                  angle: -heading * math.pi / 180,
                  child: CustomPaint(
                    size: Size(size, size),
                    painter: _DialPainter(
                      qibla: qibla,
                      heading: heading,
                      style: style,
                      aligned: aligned,
                      labels: {
                        0: context.tr('qibla_north'),
                        90: context.tr('qibla_east'),
                        180: context.tr('qibla_south'),
                        270: context.tr('qibla_west'),
                      },
                      rtl: context.isAr,
                    ),
                  ),
                ),
                // سهم ثابت يمثّل اتجاه الموبايل
                Positioned(
                  top: 0,
                  child: Icon(
                    Icons.arrow_drop_down,
                    size: 54,
                    color: AppColors.danger,
                  ),
                ),
                Container(
                  width: size * 0.42,
                  height: size * 0.42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: style.center,
                    border: Border.all(
                      color: aligned ? kQiblaOk : style.ring,
                      width: 3,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${_deg(context, qibla)}°',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: size * 0.13,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          color: style.label,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          context.tr('qibla_from_true_north'),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.3,
                            color: style.soft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('qibla_method', {
            'dec': context.num(_decl.abs().toStringAsFixed(1)),
          }),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.textSoft),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: _showCalibration,
              icon: const Icon(Icons.all_inclusive),
              label: Text(context.tr('qibla_calibrate')),
            ),
            OutlinedButton.icon(
              onPressed: () => ShareService.shareText(
                context,
                context.tr('qibla_share_text', {
                  'city': cityName,
                  'deg': _deg(context, qibla),
                  'km': groupedNum(
                    context,
                    QiblaGeo.kaabaKm(s.city.lat, s.city.lng),
                  ),
                }),
              ),
              icon: const Icon(Icons.share_outlined),
              label: Text(context.tr('qibla_share')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            key: const Key('qibla_settings'),
            leading: Icon(Icons.palette_outlined, color: AppColors.primary),
            title: Text(
              context.tr('qibla_options'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            trailing: const GoChevron(),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const QiblaSettingsPage()),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('qibla_how_title'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('qibla_how_steps'),
                  style: const TextStyle(fontSize: 17, height: 1.7),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('qibla_selected_city', {'city': cityName}),
                  style: TextStyle(fontSize: 15, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            leading: Icon(Icons.tune_rounded, color: AppColors.primary),
            title: Text(
              context.tr('qibla_manual_title'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              offset == 0
                  ? context.tr('qibla_no_offset')
                  : context.tr('qibla_offset_on', {
                      'deg': _deg(context, offset, signed: true),
                    }),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('qibla_manual_hint'),
                style: const TextStyle(fontSize: 15, height: 1.6),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 6,
                children: [
                  for (final step in const [-5.0, -1.0])
                    _StepButton(
                      label: _deg(context, step, signed: true),
                      onTap: () => s.setQiblaOffset(offset + step),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '${_deg(context, offset, signed: true)}°',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  for (final step in const [1.0, 5.0])
                    _StepButton(
                      label: _deg(context, step, signed: true),
                      onTap: () => s.setQiblaOffset(offset + step),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: raw == null
                    ? null
                    : () => _setOffsetTo(
                        s,
                        title: context.tr('qibla_mosque_title'),
                        message: context.tr('qibla_mosque_msg'),
                        target: () => qibla,
                      ),
                icon: const Icon(Icons.mosque_outlined),
                label: Text(context.tr('qibla_mosque_btn')),
              ),
              const SizedBox(height: 6),
              if (sunUp)
                OutlinedButton.icon(
                  onPressed: raw == null
                      ? null
                      : () => _setOffsetTo(
                          s,
                          title: context.tr('qibla_sun_title'),
                          message: context.tr('qibla_sun_msg', {
                            'deg': _deg(context, sun.azimuth),
                          }),
                          target: () => CompassMath.sun(
                            QiblaScreen.debugNow ?? DateTime.now(),
                            s.city.lat,
                            s.city.lng,
                          ).azimuth,
                        ),
                  icon: const Icon(Icons.wb_sunny_outlined),
                  label: Text(context.tr('qibla_sun_btn')),
                )
              else
                Text(
                  context.tr('qibla_sun_night'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                ),
              if (offset != 0) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () => _clearOffset(s),
                  icon: Icon(Icons.restart_alt, color: AppColors.danger),
                  label: Text(
                    context.tr('qibla_offset_clear'),
                    style: TextStyle(color: AppColors.danger),
                  ),
                ),
              ],
              if (_magneticPlatform || f != null) ...[
                const SizedBox(height: 8),
                Text(
                  context.tr('qibla_tech', {
                    'dec': context.num(_decl.toStringAsFixed(1)),
                    'f': f == null ? '—' : _deg(context, f),
                    'e': _deg(context, _expectedField),
                  }),
                  style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Scaffold(
        appBar: JAppBar(
          title: Text(context.tr('qibla_title')),
          bottom: TabBar(
            labelColor: AppColors.white,
            unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
            indicatorColor: AppColors.accent,
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 15),
            tabs: [
              Tab(
                icon: const Icon(Icons.explore_outlined),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(context.tr('qibla_tab_compass')),
                ),
              ),
              Tab(
                icon: const Icon(Icons.public),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(context.tr('qibla_tab_map')),
                ),
              ),
              Tab(
                icon: const Icon(Icons.wb_twilight),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(context.tr('qibla_tab_sky')),
                ),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            compass,
            const QiblaMapView(),
            QiblaSkyView(active: widget.active, now: QiblaScreen.debugNow),
          ],
        ),
      ),
    );
  }
}

/// خيارات البوصلة: الشكل، وحدة المسافة، الاهتزاز (مكانها بالإعدادات،
/// وشاشة القبلة بيها اختصار يفتحها)
class QiblaSettingsPage extends StatelessWidget {
  const QiblaSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('qibla_options'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            context.tr('qibla_style'),
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (i, k) in const [
                (0, 'qibla_style_classic'),
                (1, 'qibla_style_green'),
                (2, 'qibla_style_night'),
              ])
                ChoiceChip(
                  avatar: CircleAvatar(
                    radius: 8,
                    backgroundColor: DialStyle.of(i).ring,
                  ),
                  label: Text(context.tr(k)),
                  selected: s.qiblaStyle == i,
                  onSelected: (_) => s.setQiblaStyle(i),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('qibla_unit'),
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (v, k) in const [
                ('km', 'qibla_unit_km'),
                ('mi', 'qibla_unit_mi'),
                ('both', 'qibla_unit_both'),
              ])
                ChoiceChip(
                  label: Text(context.tr(k)),
                  selected: s.qiblaUnit == v,
                  onSelected: (_) => s.setQiblaUnit(v),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: s.qiblaVibrate,
            onChanged: s.setQiblaVibrate,
            title: Text(context.tr('qibla_vibrate')),
          ),
        ],
      ),
    );
  }
}

/// ألوان قرص البوصلة حسب الشكل المختار
class DialStyle {
  const DialStyle({
    required this.bg,
    required this.ring,
    required this.inner,
    required this.tick,
    required this.label,
    required this.soft,
    required this.center,
    required this.line,
  });
  final Color bg;
  final Color ring;
  final Color inner;
  final Color tick;
  final Color label;
  final Color soft;
  final Color center;
  final Color line;

  static DialStyle of(int i) {
    switch (i) {
      case 1:
        return const DialStyle(
          bg: Color(0xFFF1F7F2),
          ring: Color(0xFF5E9C7A),
          inner: Color(0xFFCFE3D6),
          tick: Color(0xFF7E9A8A),
          label: Color(0xFF2F5E47),
          soft: Color(0xFF5F7D6D),
          center: Color(0xFFFFFFFF),
          line: Color(0xFFC9A24E),
        );
      case 2:
        return const DialStyle(
          bg: Color(0xFF17242C),
          ring: Color(0xFF7FC4DE),
          inner: Color(0xFF2C4350),
          tick: Color(0xFF8FA9B6),
          label: Color(0xFFE6F2F7),
          soft: Color(0xFFA9C2CE),
          center: Color(0xFF1F313B),
          line: Color(0xFF8ED4EE),
        );
      default:
        return DialStyle(
          bg: AppColors.surface,
          ring: AppColors.accent,
          inner: AppColors.primarySoft,
          tick: AppColors.textSoft,
          label: AppColors.primary,
          soft: AppColors.textSoft,
          center: AppColors.surface,
          line: AppColors.accent,
        );
    }
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3),
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      onPressed: onTap,
      child: Text(label),
    ),
  );
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.qibla,
    required this.heading,
    required this.style,
    required this.aligned,
    required this.labels,
    required this.rtl,
  });
  final DialStyle style;
  final bool aligned;
  final double qibla;
  final double heading; // حتى تبقى حروف الاتجاهات معدولة للقراءة
  final Map<int, String> labels; // حروف الاتجاهات الأربعة حسب اللغة
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    canvas.drawCircle(c, r - 4, Paint()..color = style.bg);
    canvas.drawCircle(
      c,
      r - 4,
      Paint()
        ..color = aligned ? kQiblaOk : style.ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = aligned ? 6 : 4,
    );
    canvas.drawCircle(
      c,
      r - 30,
      Paint()
        ..color = style.inner
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // علامات الدرجات
    final tick = Paint()
      ..color = style.tick
      ..strokeWidth = 1.5;
    for (var d = 0; d < 360; d += 10) {
      final a = (d - 90) * math.pi / 180;
      final len = d % 90 == 0 ? 18.0 : 9.0;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - 6);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r - 6 - len);
      canvas.drawLine(p1, p2, tick);
    }

    // الاتجاهات الأربعة
    labels.forEach((deg, label) {
      final a = (deg - 90) * math.pi / 180;
      final pos = c + Offset(math.cos(a), math.sin(a)) * (r - 44);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: AppTheme.uiFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: deg == 0 ? AppColors.danger : style.label,
          ),
        ),
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      // نعدل الحرف حتى يبقى مقروء مهما لفت البوصلة
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(heading * math.pi / 180);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    });

    // خط القبلة
    final qa = (qibla - 90) * math.pi / 180;
    final dir = Offset(math.cos(qa), math.sin(qa));
    canvas.drawLine(
      c,
      c + dir * (r - 40),
      Paint()
        ..color = aligned ? kQiblaOk : style.line
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    // رمز الكعبة على طرف الخط
    final kaaba = c + dir * (r - 22);
    final rect = Rect.fromCenter(center: kaaba, width: 24, height: 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      Paint()..color = const Color(0xFF1F1A15),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top + 6, rect.width, 4),
      Paint()..color = const Color(0xFFD4A877),
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.qibla != qibla ||
      old.heading != heading ||
      old.aligned != aligned ||
      old.style != style ||
      old.rtl != rtl ||
      old.labels[0] != labels[0];
}
