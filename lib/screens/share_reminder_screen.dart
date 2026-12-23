import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/app_bar.dart';
import '../widgets/mini_player.dart';

/// "ذكّر شخص بالصلاة": بطاقة حلوة بوقت الصلاة تنرسل بالواتساب أو غيره،
/// ويا ملف تقويم (.ics) ينضاف لموبايل الشخص الثاني حتى يرن بوقتها.
/// ما يحتاج سيرفر ولا حسابات، وكل شي من الموبايل نفسه.
class ShareReminderScreen extends StatefulWidget {
  const ShareReminderScreen({super.key});

  @override
  State<ShareReminderScreen> createState() => _ShareReminderScreenState();
}

class _ShareReminderScreenState extends State<ShareReminderScreen> {
  final _key = GlobalKey();
  int _day = 0; // 0 اليوم، 1 باچر
  PrayerName? _prayer;
  int _message = 0;
  bool _busy = false;

  static const _messages = ['remind_msg_quran', 'remind_msg_hadith', ''];

  ({PrayerName prayer, DateTime time}) _pick(SettingsService s) {
    final now = PrayerService.now();
    if (_prayer == null) {
      final n = PrayerService.next(s);
      final isTomorrow = n.time.day != now.day;
      _prayer = n.prayer;
      _day = isTomorrow ? 1 : 0;
    }
    final day = DateTime(now.year, now.month, now.day + _day);
    final t = PrayerService.forDate(day, s).times[_prayer!]!;
    return (prayer: _prayer!, time: t);
  }

  Rect? _origin(BuildContext c) {
    final o = c.findRenderObject() as RenderBox?;
    return o == null || !o.hasSize
        ? null
        : o.localToGlobal(Offset.zero) & o.size;
  }

  String _shareText(
    BuildContext context,
    SettingsService s,
    PrayerName p,
    DateTime t,
  ) => context.tr('remind_share_text', {
    'prayer': context.prayer(p),
    'time': context.time(t),
    'day': context.tr(_day == 0 ? 'remind_today' : 'remind_tomorrow'),
    'city': s.city.localName(context.lang),
  });

  Future<void> _shareCard(
    BuildContext btn,
    SettingsService s,
    PrayerName p,
    DateTime t,
  ) async {
    setState(() => _busy = true);
    final origin = _origin(btn);
    final text = _shareText(context, s, p, t);
    try {
      final box =
          _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/aljoodi_reminder.png');
      await file.writeAsBytes(data!.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: text,
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('share_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareCalendar(
    BuildContext btn,
    SettingsService s,
    PrayerName p,
    DateTime t,
  ) async {
    final origin = _origin(btn);
    final title = context.tr('remind_card_title', {
      'prayer': context.prayer(p),
    });
    final desc = _shareText(context, s, p, t);
    final fail = context.tr('share_failed');
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/aljoodi_${p.key}.ics');
      await file.writeAsString(
        buildIcs(title: title, description: desc, start: t),
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/calendar')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (mounted) showSnack(context, fail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final picked = _pick(s);
    final msgKey = _messages[_message];
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('remind_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.tr('remind_intro'),
            style: TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text(context.tr('remind_today'))),
              ButtonSegment(
                value: 1,
                label: Text(context.tr('remind_tomorrow')),
              ),
            ],
            selected: {_day},
            onSelectionChanged: (v) => setState(() => _day = v.first),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in PrayerName.values)
                if (p.isPrayer)
                  ChoiceChip(
                    label: Text(context.prayer(p)),
                    selected: p == picked.prayer,
                    onSelected: (_) => setState(() => _prayer = p),
                  ),
            ],
          ),
          const SizedBox(height: 16),
          // البطاقة صورة، فحجم خطها ثابت ما يتأثر بتكبير خط الموبايل
          RepaintBoundary(
            key: _key,
            child: MediaQuery.withNoTextScaling(
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: Container(
                  decoration: BoxDecoration(
                    // ألوان ثابتة حتى الصورة تطلع نفسها بالليلي والنهاري
                    gradient: const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: [
                        Color(0xFFB4501A),
                        Color(0xFFE0782F),
                        Color(0xFFE99AAE),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 26, 20, 14),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.mosque_rounded,
                        color: Color(0xFFFFE2A6),
                        size: 46,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        context.tr('remind_card_title', {
                          'prayer': context.prayer(picked.prayer),
                        }),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              context.time(picked.time),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 64,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        '${context.tr(_day == 0 ? 'remind_today' : 'remind_tomorrow')} • ${s.city.localName(context.lang)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFFCEBC4),
                          fontSize: 17,
                        ),
                      ),
                      if (msgKey.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: 260,
                              child: Text(
                                context.tr(msgKey),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  height: 1.6,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        AppConfig.appNameAr,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(context.tr('remind_message'), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (var i = 0; i < _messages.length; i++)
                ChoiceChip(
                  label: Text(
                    context.tr(
                      i == 2 ? 'remind_msg_none' : '${_messages[i]}_short',
                    ),
                  ),
                  selected: i == _message,
                  onSelected: (_) => setState(() => _message = i),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Builder(
            builder: (b) => FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () => _shareCard(b, s, picked.prayer, picked.time),
              icon: const Icon(Icons.share_rounded),
              label: Text(context.tr('remind_share_card')),
            ),
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (b) => OutlinedButton.icon(
              onPressed: () => _shareCalendar(b, s, picked.prayer, picked.time),
              icon: const Icon(Icons.event_available_rounded),
              label: Text(context.tr('remind_share_calendar')),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('remind_calendar_hint'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

/// ملف تقويم بسيط (iCalendar) بموعد واحد ويا تنبيه بوقته.
/// الوقت يتكتب بتوقيت عالمي (Z) حتى يطلع صح بأي موبايل وأي منطقة.
String buildIcs({
  required String title,
  required String description,
  required DateTime start,
  Duration length = const Duration(minutes: 15),
}) {
  String utc(DateTime d) {
    final u = d.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${u.year}${two(u.month)}${two(u.day)}T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
  }

  String esc(String v) => v
      .replaceAll(r'\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll('\n', r'\n');
  final stamp = utc(DateTime.now());
  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Aljoodi//Prayer Reminder//AR',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'BEGIN:VEVENT',
    'UID:${start.millisecondsSinceEpoch}-${title.hashCode.abs()}@aljoodi',
    'DTSTAMP:$stamp',
    'DTSTART:${utc(start)}',
    'DTEND:${utc(start.add(length))}',
    'SUMMARY:${esc(title)}',
    'DESCRIPTION:${esc(description)}',
    'BEGIN:VALARM',
    'ACTION:DISPLAY',
    'DESCRIPTION:${esc(title)}',
    'TRIGGER:PT0M',
    'END:VALARM',
    'END:VEVENT',
    'END:VCALENDAR',
    '',
  ].join('\r\n');
}
