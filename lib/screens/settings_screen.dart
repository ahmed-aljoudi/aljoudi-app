import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/city.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final today = PrayerService.today(s);
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          const SectionTitle(
            'المدينة وطريقة الحساب',
            icon: Icons.location_city,
          ),
          Card(
            child: Column(
              children: [
                _PickerTile(
                  icon: Icons.location_on,
                  title: 'المدينة',
                  value: s.city.name,
                  onTap: () async {
                    final i = await _pick(context, 'اختر المدينة', [
                      for (final c in kCities) c.name,
                    ], s.cityIndex);
                    if (i != null) s.setCity(i);
                  },
                ),
                const Divider(height: 1),
                _PickerTile(
                  icon: Icons.calculate,
                  title: 'طريقة حساب المواقيت',
                  value: s.methodName,
                  onTap: () async {
                    final i = await _pick(context, 'طريقة الحساب', [
                      for (final m in kCalcMethods) m.name,
                    ], kCalcMethods.indexWhere((m) => m.key == s.methodKey));
                    if (i != null) s.setMethod(kCalcMethods[i].key);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.wb_sunny_outlined,
                    color: AppColors.green,
                    size: 28,
                  ),
                  title: const Text(
                    'وقت العصر على المذهب الحنفي',
                    style: TextStyle(fontSize: 19),
                  ),
                  subtitle: const Text(
                    'إذا مطفي: حساب الجمهور (أبكر)',
                    style: TextStyle(fontSize: 15),
                  ),
                  value: s.hanafiAsr,
                  onChanged: s.setHanafiAsr,
                ),
              ],
            ),
          ),
          const SectionTitle('تعديل المواقيت بالدقائق', icon: Icons.tune),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'إذا وقت مسجدك أو تقويم منطقتك يختلف بكم دقيقة، عدّله من هنا.',
              style: TextStyle(fontSize: 16, color: AppColors.textSoft),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (final p in PrayerName.values)
                  _OffsetRow(
                    label: p.ar,
                    time: Arabic.time12(today.times[p]!),
                    value: s.offsets[p.key] ?? 0,
                    onChanged: (v) => s.setOffset(p.key, v),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await confirmAction(
                        context,
                        title: 'إرجاع التعديلات',
                        message: 'راح ترجع كل تعديلات الدقائق إلى صفر. متأكد؟',
                        confirmLabel: 'نعم، ارجعها',
                      );
                      if (ok) {
                        await s.resetOffsets();
                        if (context.mounted) {
                          showSnack(context, 'رجعت المواقيت للحساب الأصلي');
                        }
                      }
                    },
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('إرجاع كل التعديلات إلى صفر'),
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('التنبيهات', icon: Icons.notifications_active),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.alarm,
                    color: AppColors.green,
                    size: 28,
                  ),
                  title: const Text(
                    'تنبيه قبل الأذان',
                    style: TextStyle(fontSize: 19),
                  ),
                  subtitle: Text(
                    'قبل ${Arabic.digits(s.minutesBefore)} دقائق',
                    style: const TextStyle(fontSize: 15),
                  ),
                  value: s.notifyBefore,
                  onChanged: s.setNotifyBefore,
                ),
                const Divider(height: 1),
                _PickerTile(
                  icon: Icons.timer,
                  title: 'كم دقيقة قبل الأذان',
                  value: '${Arabic.digits(s.minutesBefore)} دقائق',
                  onTap: () async {
                    const options = [5, 10, 15, 20, 30];
                    final i = await _pick(context, 'التنبيه قبل الأذان بـ', [
                      for (final o in options) '${Arabic.digits(o)} دقائق',
                    ], options.indexOf(s.minutesBefore));
                    if (i != null) s.setMinutesBefore(options[i]);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.campaign,
                    color: AppColors.green,
                    size: 28,
                  ),
                  title: const Text(
                    'تنبيه وقت الأذان',
                    style: TextStyle(fontSize: 19),
                  ),
                  value: s.notifyAtAdhan,
                  onChanged: s.setNotifyAtAdhan,
                ),
                if (!kIsWeb)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: () async {
                            final ok =
                                await NotificationService.requestPermissions();
                            await NotificationService.reschedule(s);
                            if (context.mounted) {
                              showSnack(
                                context,
                                ok
                                    ? 'التنبيهات مفعّلة ✅'
                                    : 'افتح إعدادات الجهاز واسمح بتنبيهات الجودي',
                              );
                            }
                          },
                          icon: const Icon(Icons.verified_user),
                          label: const Text('السماح بالتنبيهات'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: NotificationService.showTest,
                          icon: const Icon(Icons.notifications),
                          label: const Text('جرّب تنبيه هسه'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SectionTitle('حجم الخط', icon: Icons.format_size),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'حجم خط التطبيق',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<double>(
                    segments: const [
                      ButtonSegment(
                        value: 1.0,
                        label: Text('عادي', style: TextStyle(fontSize: 17)),
                      ),
                      ButtonSegment(
                        value: 1.15,
                        label: Text('كبير', style: TextStyle(fontSize: 17)),
                      ),
                      ButtonSegment(
                        value: 1.3,
                        label: Text(
                          'كبير جداً',
                          style: TextStyle(fontSize: 17),
                        ),
                      ),
                    ],
                    selected: {s.textScale},
                    onSelectionChanged: (v) => s.setTextScale(v.first),
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'حجم خط المصحف: ${Arabic.digits(s.quranFontSize.round())}',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Slider(
                    value: s.quranFontSize,
                    min: 20,
                    max: 48,
                    divisions: 14,
                    activeColor: AppColors.green,
                    onChanged: s.setQuranFontSize,
                  ),
                  Text(
                    'بِسْمِ اللَّهِ الرَّحْمَـٰنِ الرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.quranFont,
                      fontSize: s.quranFontSize,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Future<int?> _pick(
    BuildContext context,
    String title,
    List<String> options,
    int current,
  ) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.white,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.green,
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text(
                      options[i],
                      style: const TextStyle(fontSize: 20),
                    ),
                    trailing: i == current
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold,
                            size: 28,
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, i),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.green, size: 28),
      title: Text(title, style: const TextStyle(fontSize: 19)),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontSize: 17,
          color: AppColors.greenMid,
          fontWeight: FontWeight.w700,
        ),
      ),
      trailing: const Icon(
        Icons.arrow_back_ios_new,
        size: 18,
        color: AppColors.gold,
      ),
      onTap: onTap,
    );
  }
}

class _OffsetRow extends StatelessWidget {
  const _OffsetRow({
    required this.label,
    required this.time,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final String time;
  final int value;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final sign = value > 0 ? '+' : '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  time,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSoft,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          IconButton.filledTonal(
            onPressed: () => onChanged(value - 1),
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 64,
            child: Text(
              '${Arabic.digits('$sign$value')} د',
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton.filledTonal(
            onPressed: () => onChanged(value + 1),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
