import 'dart:async';
import 'dart:math' as math;

import 'package:hijri/hijri_calendar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/fasting_data.dart';
import '../l10n/strings.dart';
import '../screens/tasbeeh_screen.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';
import '../widgets/common.dart';

/// تصميم «البارز» لشاشة الجودي (أحمد ٢٥ ك١): مربعات بارزة ناعمة على رمادي
/// فاتح، كحلي ويا أصفر، والعداد بحبّات كحلية. فكرة الصورة اللي دزها بس.
class SoftLook {
  SoftLook._();
  static const bg = Color(0xFFE3E6EC);
  static const navy = Color(0xFF1E2F86);
  static const ink = Color(0xFF1B2347);
  static const soft = Color(0xFF6B7392);
  static const yellow = Color(0xFFF2B300);

  /// مربع بارز
  static BoxDecoration raised([double r = 26]) => BoxDecoration(
    color: bg,
    borderRadius: BorderRadius.circular(r),
    boxShadow: const [
      BoxShadow(color: Colors.white, offset: Offset(-6, -6), blurRadius: 14),
      BoxShadow(color: Color(0x66A3A9BA), offset: Offset(6, 6), blurRadius: 14),
    ],
  );

  /// مربع غاطس (للشريط وللأرقام الصغيرة)
  static BoxDecoration inset([double r = 20]) => BoxDecoration(
    borderRadius: BorderRadius.circular(r),
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFD2D6DF), Color(0xFFF1F3F7)],
    ),
  );
}

/// الصفحة الأولى بالتصميم البارز: مربعات موزّعة بعمودين (فكرة توزيع الأيقونات
/// بصورة أحمد): الساعة والتاريخ، الصلاة القادمة ويا العدّاد، قوس الوقت،
/// الشروق، الصلوات الخمس، أزرار سريعة، ومسبحة بدكّة.
class SoftClockFace extends StatelessWidget {
  const SoftClockFace({super.key, required this.settings, this.onOpenApp});
  final SettingsService settings;

  /// يفتح التطبيق على القسم (quran، tasbeeh، qibla، adhkar)
  final void Function(String section)? onOpenApp;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final now = PrayerService.now();
    final next = PrayerService.next(s);
    var left = next.time.difference(now);
    if (left.isNegative) left = Duration.zero;
    final hijri =
        Fasting.hijri(now, s.hijriOffset) ??
        HijriCalendar.fromDate(DateTime(now.year, now.month, now.day));
    final hijriText = context.tr('home_hijri_date', {
      'd': context.num(hijri.hDay),
      'm': context.isAr
          ? hijri.longMonthName
          : Arabic.hijriMonthEn(hijri.hMonth),
      'y': context.num(hijri.hYear),
    });
    final dayFrac = (now.hour * 60 + now.minute) / (24 * 60);
    final today = PrayerService.today(s);
    final sunrise = today.times[PrayerName.sunrise]!;
    String two(int v) => context.num(v).padLeft(2, context.isAr ? '٠' : '0');
    const gap = 14.0;

    Widget pill(int v, String label) => Column(
      children: [
        Container(
          width: 56,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: SoftLook.navy,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            two(v),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: SoftLook.soft, fontSize: 12)),
      ],
    );

    Widget card(Widget child, {Key? key, double pad = 12}) => Container(
      key: key,
      padding: EdgeInsets.all(pad),
      decoration: SoftLook.raised(22),
      child: child,
    );

    Widget quick(IconData icon, String label, String key) => Expanded(
      child: InkWell(
        key: ValueKey(key),
        onTap: onOpenApp == null
            ? null
            : () => onOpenApp!(key.replaceFirst('soft_q_', '')),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: SoftLook.raised(14),
              child: Icon(icon, color: SoftLook.navy, size: 24),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: const TextStyle(color: SoftLook.ink, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );

    // إذا الشاشة صغيرة أو الخط مكبّر، كل المربعات تصغر سوا بدل ما تنقص
    return LayoutBuilder(
      builder: (context, box) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: math.max(0, box.maxWidth - 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ١. الساعة والتاريخ ويا شريط اليوم
                card(
                  key: const ValueKey('soft_clock_card'),
                  Row(
                    children: [
                      // ١١:٣٠ م أعرض من ٦:٣٥ م: تصغر بدل ما تطلع برة المربع
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            context.time(now),
                            style: const TextStyle(
                              color: SoftLook.ink,
                              fontSize: 42,
                              fontWeight: FontWeight.w300,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${Arabic.weekdayFor(now, context.lang)}، $hijriText',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: SoftLook.ink,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              Arabic.gregorianFor(now, context.lang),
                              style: const TextStyle(
                                color: SoftLook.soft,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 8,
                              decoration: SoftLook.inset(8),
                              alignment: AlignmentDirectional.centerStart,
                              child: FractionallySizedBox(
                                widthFactor: dayFrac.clamp(0.03, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: SoftLook.navy,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: gap),
                // ٢. الصلاة القادمة ووقتها، والعدّاد بحبّات كحلية
                card(
                  key: const ValueKey('soft_next_card'),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('lock_next_title'),
                              style: const TextStyle(
                                color: SoftLook.soft,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              context.prayer(next.prayer),
                              style: const TextStyle(
                                color: SoftLook.navy,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            Text(
                              context.time(next.time),
                              style: const TextStyle(
                                color: SoftLook.ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // مثل الساعة فوك: الساعات يسار، بعدها الدقايق، والثواني يمين
                      // (أحمد ٢٥ ك١: «الدقاق والثواني بالعكس»)
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          key: const ValueKey('soft_countdown'),
                          children: [
                            pill(left.inHours, context.tr('soft_hours')),
                            const SizedBox(width: 6),
                            pill(
                              left.inMinutes % 60,
                              context.tr('soft_minutes'),
                            ),
                            const SizedBox(width: 6),
                            pill(
                              left.inSeconds % 60,
                              context.tr('soft_seconds'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: gap),
                // ٣. قوس الوقت الباقي، والشروق (فكرة مني: نهاية وقت الفجر)
                Row(
                  children: [
                    // مكان النسبة (أحمد ٢٥ ك١: «خلي مكانها استماع»): تشغيل
                    // وإيقاف التلاوة من فوق القفل، بنفس مشغّل التطبيق
                    Expanded(
                      child: card(
                        key: const ValueKey('soft_listen_card'),
                        SizedBox(
                          height: 104,
                          child: SoftListenTile(onOpenApp: onOpenApp),
                        ),
                      ),
                    ),
                    const SizedBox(width: gap),
                    Expanded(
                      child: card(
                        key: const ValueKey('soft_sunrise_card'),
                        SizedBox(
                          height: 104,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.wb_twilight_rounded,
                                  color: SoftLook.yellow,
                                  size: 34,
                                ),
                                Text(
                                  context.prayer(PrayerName.sunrise),
                                  style: const TextStyle(
                                    color: SoftLook.soft,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  context.time(sunrise),
                                  style: const TextStyle(
                                    color: SoftLook.ink,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  context.tr('soft_sunrise_hint'),
                                  style: const TextStyle(
                                    color: SoftLook.soft,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: gap),
                // ٤. الصلوات الخمس، والقادمة بالأصفر
                card(
                  key: const ValueKey('soft_prayers'),
                  pad: 10,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final p in PrayerName.values)
                        if (p.isPrayer)
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _PrayerChip(
                                name: context.prayer(p),
                                // الصلاة الجاية بنفس وقت بطاقتها فوك (بعد العشاء
                                // الجاية فجر باجر، مو فجر اليوم)
                                time: context
                                    .time(
                                      p == next.prayer
                                          ? next.time
                                          : today.times[p]!,
                                    )
                                    .split(' ')
                                    .first,
                                next: p == next.prayer,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: gap),
                // ٥. أزرار سريعة تفتح التطبيق
                card(
                  key: const ValueKey('soft_quick'),
                  pad: 10,
                  Row(
                    children: [
                      quick(
                        Icons.menu_book_rounded,
                        context.tr('soft_q_quran'),
                        'soft_q_quran',
                      ),
                      quick(
                        Icons.blur_circular_rounded,
                        context.tr('soft_q_tasbeeh'),
                        'soft_q_tasbeeh',
                      ),
                      quick(
                        Icons.explore_rounded,
                        context.tr('soft_q_qibla'),
                        'soft_q_qibla',
                      ),
                      quick(
                        Icons.auto_stories_rounded,
                        context.tr('soft_q_adhkar'),
                        'soft_q_adhkar',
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

/// مربع الاستماع: اسم السورة والقارئ، وأزرار السابق والتشغيل والتالي.
/// الأوامر تروح لمشغّل التطبيق نفسه (ماكو مشغّل ثاني). إذا ماكو تلاوة محمّلة
/// أو التطبيق مسكّر، يطلع زر «افتح الاستماع» يفتح قسم الاستماع.
class SoftListenTile extends StatefulWidget {
  const SoftListenTile({super.key, this.onOpenApp});
  final void Function(String section)? onOpenApp;

  static const channel = MethodChannel('aljoodi/lock_media');

  @override
  State<SoftListenTile> createState() => _SoftListenTileState();
}

class _SoftListenTileState extends State<SoftListenTile> {
  Map<Object?, Object?>? _state;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _read();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _read());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _read() async {
    Map<Object?, Object?>? st;
    try {
      st = await SoftListenTile.channel.invokeMethod<Map<Object?, Object?>>(
        'state',
      );
    } catch (_) {
      st = null;
    }
    if (mounted) setState(() => _state = st);
  }

  Future<void> _send(String m) async {
    try {
      await SoftListenTile.channel.invokeMethod(m);
    } catch (_) {}
    await _read();
  }

  /// يكمل «صوت فقط» من وين وقف، وإذا ما اكو مكان يفتح قسم الاستماع
  Future<void> _resume() async {
    bool ok;
    try {
      ok = await SoftListenTile.channel.invokeMethod<bool>('resume') ?? false;
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      // التطبيق مسكّر (أو ما اكو مكان): يفتح ويكمل «صوت فقط» بنفسه
      widget.onOpenApp?.call('listen_play');
      return;
    }
    await _read();
  }

  /// [twice]: يشتغل بس بضغطتين (حتى ما يشتغل بالجيب بالغلط)
  Widget _btn(
    IconData icon,
    String label,
    String key,
    VoidCallback? onTap, {
    bool twice = false,
  }) => InkWell(
    key: ValueKey(key),
    onTap: twice ? () {} : onTap,
    onDoubleTap: twice ? onTap : null,
    borderRadius: BorderRadius.circular(14),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: SoftLook.raised(12),
            child: Icon(
              icon,
              color: onTap == null
                  ? SoftLook.soft.withValues(alpha: 0.4)
                  : SoftLook.navy,
              size: 24,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: SoftLook.soft, fontSize: 10),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final st = _state;
    final head = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.graphic_eq_rounded, color: SoftLook.yellow, size: 18),
        const SizedBox(width: 4),
        Text(
          context.tr('soft_listen_title'),
          style: const TextStyle(
            color: SoftLook.ink,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
    if (st == null) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            head,
            const SizedBox(height: 6),
            _btn(
              Icons.play_arrow_rounded,
              context.tr('soft_listen_open'),
              'soft_listen_open',
              _resume,
              twice: true,
            ),
            const SizedBox(height: 2),
            Text(
              context.tr('soft_listen_twice'),
              key: const ValueKey('soft_listen_twice'),
              style: const TextStyle(color: SoftLook.soft, fontSize: 9),
            ),
          ],
        ),
      );
    }
    final playing = st['playing'] == true;
    final live = st['live'] == true;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          head,
          SizedBox(
            width: 150,
            child: Text(
              '${st['title'] ?? ''}',
              key: const ValueKey('soft_listen_now'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: SoftLook.navy, fontSize: 12),
            ),
          ),
          const SizedBox(height: 2),
          // مثل أي مشغّل: السابق يسار والتالي يمين
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _btn(
                  Icons.skip_previous_rounded,
                  context.tr('soft_listen_prev'),
                  'soft_listen_prev',
                  live || st['hasPrevious'] != true
                      ? null
                      : () => _send('previous'),
                ),
                _btn(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  context.tr(
                    playing ? 'soft_listen_pause' : 'soft_listen_play',
                  ),
                  'soft_listen_toggle',
                  () => _send('toggle'),
                  // التشغيل بضغطتين، والإيقاف بضغطة وحدة
                  twice: !playing,
                ),
                _btn(
                  Icons.skip_next_rounded,
                  context.tr('soft_listen_next'),
                  'soft_listen_next',
                  live || st['hasNext'] != true ? null : () => _send('next'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerChip extends StatelessWidget {
  const _PrayerChip({
    required this.name,
    required this.time,
    required this.next,
  });
  final String name;
  final String time;
  final bool next;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 50,
        height: 50,
        alignment: Alignment.center,
        decoration: next
            ? const BoxDecoration(
                color: SoftLook.yellow,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x66F2B300),
                    offset: Offset(2, 4),
                    blurRadius: 10,
                  ),
                ],
              )
            : const BoxDecoration(
                color: SoftLook.bg,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white,
                    offset: Offset(-4, -4),
                    blurRadius: 8,
                  ),
                  BoxShadow(
                    color: Color(0x66A3A9BA),
                    offset: Offset(4, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
        child: FittedBox(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Text(
              time,
              style: TextStyle(
                color: next ? Colors.white : SoftLook.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        name,
        style: TextStyle(
          color: next ? SoftLook.navy : SoftLook.soft,
          fontSize: 13,
          fontWeight: next ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
    ],
  );
}

/// المسبحة بالتصميم البارز: زر دائري بارز تدكّه، والعدد كحلي، والحبّات صفر،
/// ومربعين صغار للمجموع والهدف.
class SoftTasbeeh extends StatefulWidget {
  const SoftTasbeeh({super.key, required this.settings});
  final SettingsService settings;

  @override
  State<SoftTasbeeh> createState() => _SoftTasbeehState();
}

class _SoftTasbeehState extends State<SoftTasbeeh> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final all = allTasbeeh(s);
    final p = all[_i % all.length];
    final count = s.tasbeehCount(p.key);
    final total = all.fold<int>(0, (a, x) => a + s.tasbeehCount(x.key));
    final target = tasbeehTargetFor(s, p);
    final t = target <= 0 ? 33 : target;
    final inRound = count % t;
    final size = MediaQuery.of(context).size;
    final big = math.min(size.width * 0.78, size.height * 0.42);

    void tap() =>
        tasbeehCount(s, p.key, target: target, sound: s.lockTasbeehBead);

    Widget small(String label, String value, Key key) => Expanded(
      child: Container(
        key: key,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: SoftLook.raised(20),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(color: SoftLook.soft, fontSize: 14),
            ),
            Text(
              value,
              style: const TextStyle(
                color: SoftLook.navy,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );

    return GestureDetector(
      key: const ValueKey('lock_tasbeeh'),
      behavior: HitTestBehavior.opaque,
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: context.tr('tasbeeh_title'),
                  onPressed: () =>
                      setState(() => _i = (_i + all.length - 1) % all.length),
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: SoftLook.soft,
                    size: 34,
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      p.text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.duaFont,
                        color: SoftLook.navy,
                        fontSize: 40,
                        height: 1.6,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.tr('tasbeeh_title'),
                  onPressed: () => setState(() => _i = (_i + 1) % all.length),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: SoftLook.soft,
                    size: 34,
                  ),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: SizedBox(
                  width: big,
                  height: big,
                  child: CustomPaint(
                    painter: _DotsPainter(inRound, t),
                    child: Center(
                      child: GestureDetector(
                        key: const ValueKey('soft_tap_button'),
                        onTap: tap,
                        child: Container(
                          width: big * 0.62,
                          height: big * 0.62,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: SoftLook.bg,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white,
                                offset: Offset(-8, -8),
                                blurRadius: 18,
                              ),
                              BoxShadow(
                                color: Color(0x77A3A9BA),
                                offset: Offset(8, 8),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: Text(
                            context.num(count),
                            key: const Key('look_count'),
                            style: TextStyle(
                              color: SoftLook.navy,
                              fontSize: big * 0.17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                small(
                  context.tr('tasbeeh_total'),
                  context.num(total),
                  const ValueKey('lock_tasbeeh_total'),
                ),
                // مربع «الدورة» انشال (أحمد ٢٥ ك١: «خلي العدد والمجموع
                // وتصفير وصوت وخلص»)
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    key: const ValueKey('lock_tasbeeh_reset'),
                    onPressed: count == 0
                        ? null
                        : () async {
                            final ok = await confirmAction(
                              context,
                              title: context.tr('tasbeeh_reset_title'),
                              message: context.tr('tasbeeh_reset_message', {
                                'name': p.text,
                              }),
                              confirmLabel: context.tr('tasbeeh_reset_confirm'),
                            );
                            if (!ok) return;
                            await s.setTasbeehCount(p.key, 0);
                            if (mounted) setState(() {});
                          },
                    icon: const Icon(
                      Icons.restart_alt_rounded,
                      color: SoftLook.soft,
                    ),
                    label: Text(
                      context.tr('tasbeeh_reset'),
                      style: const TextStyle(
                        color: SoftLook.soft,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton.icon(
                    key: const ValueKey('lock_tasbeeh_sound'),
                    onPressed: () async {
                      await s.setLockTasbeehSound(!s.lockTasbeehSound);
                      if (mounted) setState(() {});
                    },
                    icon: Icon(
                      s.lockTasbeehSound
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      color: SoftLook.soft,
                    ),
                    label: Text(
                      context.tr(
                        s.lockTasbeehSound ? 'lock_sound_on' : 'lock_sound_off',
                      ),
                      style: const TextStyle(
                        color: SoftLook.soft,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// حبّات حول الزر: اللي انعدّت صفر، والباقي رمادي غاطس
class _DotsPainter extends CustomPainter {
  _DotsPainter(this.done, this.target);
  final int done;
  final int target;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.9;
    final n = target.clamp(1, 40);
    final lit = target <= 40 ? done : (done * 40 / target).floor();
    final dot = size.shortestSide * 0.028;
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + 2 * math.pi * i / n;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      if (i < lit) {
        canvas.drawCircle(p, dot, Paint()..color = SoftLook.yellow);
      } else {
        canvas.drawCircle(
          p.translate(1, 1),
          dot,
          Paint()..color = const Color(0x55A3A9BA),
        );
        canvas.drawCircle(p, dot, Paint()..color = const Color(0xFFD6DAE2));
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      old.done != done || old.target != target;
}
