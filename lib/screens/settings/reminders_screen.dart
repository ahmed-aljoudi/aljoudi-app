import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/prayer_service.dart';
import '../../services/salawat.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'alert_sounds_screen.dart';
import 'dhikr_voice_sheet.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// التذكيرات: الأذكار، الاستغفار، الفجر، قيام الليل، الضحى، الوتر، السنن، حديث اليوم
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  String _time(BuildContext context, int minute) =>
      context.time(DateTime(2000, 1, 1, minute ~/ 60, minute % 60));

  Future<int?> _pickTime(BuildContext context, int minute) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    return t == null ? null : t.hour * 60 + t.minute;
  }

  Widget _timeTile(
    BuildContext context, {
    required IconData icon,
    required String titleKey,
    String? subtitleKey,
    required bool on,
    required int minute,
    required ValueChanged<bool> onToggle,
    required ValueChanged<int> onTime,
  }) {
    return Column(
      children: [
        SwitchListTile(
          secondary: Icon(icon, color: AppColors.primary),
          title: Text(
            context.tr(titleKey),
            style: const TextStyle(fontSize: 18),
          ),
          subtitle: subtitleKey == null ? null : Text(context.tr(subtitleKey)),
          value: on,
          onChanged: onToggle,
        ),
        if (on)
          ListTile(
            contentPadding: const EdgeInsetsDirectional.only(
              start: 72,
              end: 16,
            ),
            title: Text(context.tr('at_time')),
            trailing: TextButton(
              onPressed: () async {
                final m = await _pickTime(context, minute);
                if (m != null) onTime(m);
              },
              child: Text(
                _time(context, minute),
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('reminders_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          // دعاء الركوب بالسيارة: بالأعلى حتى يبين
          if (SystemService.android) const CarDuaCard(),
          // ---------- الفجر والصلوات المستحبة ----------
          SectionTitle(context.tr('sec_voluntary'), icon: Icons.nights_stay),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.alarm, color: AppColors.primary),
                  title: Text(context.tr('fajr_wake')),
                  subtitle: Text(context.tr('fajr_wake_hint')),
                  value: s.fajrWakeOn,
                  onChanged: (v) => s.setExtras(fajrWake: v),
                ),
                if (s.fajrWakeOn)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final m in const [10, 20, 30, 45, 60])
                          ChoiceChip(
                            label: Text(
                              context.tr('minutes_n', {'n': context.num(m)}),
                            ),
                            selected: s.fajrWakeMinutes == m,
                            onSelected: (_) => s.setExtras(fajrWakeMin: m),
                          ),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                SwitchListTile(
                  key: const Key('sunrise_alert'),
                  secondary: Icon(
                    Icons.wb_twilight_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('sunrise_alert')),
                  subtitle: Text(context.tr('sunrise_alert_hint')),
                  value: s.sunriseOn,
                  onChanged: (v) => s.setExtras(sunrise: v),
                ),
                if (s.sunriseOn)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final m in const [10, 15, 20, 30])
                          ChoiceChip(
                            label: Text(
                              context.tr('minutes_n', {'n': context.num(m)}),
                            ),
                            selected: s.sunriseMinutes == m,
                            onSelected: (_) => s.setExtras(sunriseMin: m),
                          ),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(Icons.bedtime, color: AppColors.primary),
                  title: Text(context.tr('tahajjud')),
                  subtitle: Text(context.tr('tahajjud_hint')),
                  value: s.tahajjudOn,
                  onChanged: (v) => s.setExtras(tahajjud: v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(Icons.wb_sunny, color: AppColors.primary),
                  title: Text(context.tr('duha')),
                  subtitle: Text(context.tr('duha_hint')),
                  value: s.duhaOn,
                  onChanged: (v) => s.setExtras(duha: v),
                ),
                const Divider(height: 1),
                _timeTile(
                  context,
                  icon: Icons.star_half,
                  titleKey: 'witr',
                  subtitleKey: 'witr_hint',
                  on: s.witrOn,
                  minute: s.witrMinute,
                  onToggle: (v) => s.setExtras(witr: v),
                  onTime: (m) => s.setExtras(witrAt: m),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    Icons.format_list_numbered,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('rawatib')),
                  subtitle: Text(context.tr('rawatib_hint')),
                  value: s.rawatibOn,
                  onChanged: (v) => s.setExtras(rawatib: v),
                ),
              ],
            ),
          ),

          // ---------- الأذكار ----------
          SectionTitle(context.tr('sec_adhkar'), icon: Icons.menu_book),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.wb_twilight, color: AppColors.primary),
                  title: Text(context.tr('after_fajr_maghrib')),
                  subtitle: Text(
                    context.tr('after_fajr_maghrib_hint_n', {
                      'n': context.num(s.afterPrayerMinutes),
                    }),
                  ),
                  value: s.afterFajrMaghribOn,
                  onChanged: (v) => s.setExtras(afterFajrMaghrib: v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  key: const ValueKey('after_others_switch'),
                  secondary: Icon(Icons.mosque, color: AppColors.primary),
                  title: Text(context.tr('after_others')),
                  subtitle: Text(
                    context.tr('after_others_hint_n', {
                      'n': context.num(s.afterPrayerMinutes),
                    }),
                  ),
                  value: s.afterOthersOn,
                  onChanged: s.setAfterOthers,
                ),
                // أحمد ٣١ ك١: «ضيف اختيار الدقايق»: بعد كم دقيقة من الأذان
                if (s.afterFajrMaghribOn || s.afterOthersOn) ...[
                  const Divider(height: 1),
                  Padding(
                    key: const ValueKey('after_minutes_row'),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('after_minutes_title'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final m in SettingsService.kAfterPrayerMinutes)
                              ChoiceChip(
                                key: ValueKey('after_min_$m'),
                                label: Text(
                                  context.tr('minutes_n', {
                                    'n': context.num(m),
                                  }),
                                ),
                                selected: s.afterPrayerMinutes == m,
                                onSelected: (_) => s.setAfterPrayerMinutes(m),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 1),
                SwitchListTile(
                  key: const ValueKey('adhkar_audio_switch'),
                  secondary: Icon(
                    Icons.volume_up_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('adhkar_audio')),
                  subtitle: Text(context.tr('adhkar_audio_hint')),
                  value: s.adhkarAudioOn,
                  onChanged: s.setAdhkarAudio,
                ),
                if (s.adhkarAudioOn) ...[
                  const Divider(height: 1),
                  ListTile(
                    key: const ValueKey('dhikr_voice_tile'),
                    leading: Icon(
                      Icons.record_voice_over_rounded,
                      color: AppColors.primary,
                    ),
                    title: Text(context.tr('dhikr_voice_pick')),
                    subtitle: Text(dhikrVoiceLabel(context, s)),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => showDhikrVoiceSheet(context),
                  ),
                ],
                const Divider(height: 1),
                _timeTile(
                  context,
                  icon: Icons.light_mode,
                  titleKey: 'remind_morning',
                  on: s.morningAdhkarOn,
                  minute: s.morningAdhkarMinute,
                  onToggle: (v) => s.setAdhkarReminder('morning', on: v),
                  onTime: (m) => s.setAdhkarReminder('morning', minute: m),
                ),
                const Divider(height: 1),
                _timeTile(
                  context,
                  icon: Icons.dark_mode,
                  titleKey: 'remind_evening',
                  on: s.eveningAdhkarOn,
                  minute: s.eveningAdhkarMinute,
                  onToggle: (v) => s.setAdhkarReminder('evening', on: v),
                  onTime: (m) => s.setAdhkarReminder('evening', minute: m),
                ),
                const Divider(height: 1),
                _timeTile(
                  context,
                  icon: Icons.bed,
                  titleKey: 'remind_sleep',
                  on: s.sleepAdhkarOn,
                  minute: s.sleepAdhkarMinute,
                  onToggle: (v) => s.setAdhkarReminder('sleep', on: v),
                  onTime: (m) => s.setAdhkarReminder('sleep', minute: m),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.music_note, color: AppColors.primary),
                  title: Text(context.tr('adhkar_sound')),
                  subtitle: Text(
                    AlertSoundsScreen.soundName(context, s.adhkarSound),
                  ),
                  trailing: const GoChevron(),
                  onTap: () async {
                    final id = await AlertSoundsScreen.pickSound(
                      context,
                      s.adhkarSound,
                    );
                    if (id != null) await s.setAdhkarSound(id);
                  },
                ),
              ],
            ),
          ),

          // ---------- وقت النوم (يسكت الاستغفار والصلاة على النبي ﷺ) ----------
          SectionTitle(context.tr('sec_sleep_quiet'), icon: Icons.bedtime),
          const _SleepQuietCard(),

          // ---------- الاستغفار والذكر ----------
          SectionTitle(context.tr('sec_dhikr'), icon: Icons.favorite),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.favorite_border,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('dhikr_reminder')),
                  subtitle: Text(context.tr('dhikr_reminder_hint')),
                  value: s.dhikrReminderOn,
                  onChanged: (v) => s.setDhikrReminder(on: v),
                ),
                if (s.dhikrReminderOn) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final m in kDhikrEvery)
                          ChoiceChip(
                            label: Text(context.tr('salawat_e$m')),
                            selected: s.dhikrEvery == m,
                            onSelected: (_) =>
                                s.setDhikrReminder(everyMinutes: m),
                          ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: Icon(Icons.music_note, color: AppColors.primary),
                    title: Text(context.tr('dhikr_sound')),
                    subtitle: Text(
                      AlertSoundsScreen.soundName(context, s.dhikrSound),
                    ),
                    trailing: const GoChevron(),
                    onTap: () async {
                      final id = await AlertSoundsScreen.pickSound(
                        context,
                        s.dhikrSound,
                      );
                      if (id != null) await s.setDhikrReminder(sound: id);
                    },
                  ),
                ],
              ],
            ),
          ),

          // ---------- الصلاة على النبي ﷺ ----------
          SectionTitle(context.tr('sec_salawat'), icon: Icons.brightness_5),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.brightness_5_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('salawat_reminder')),
                  subtitle: Text(context.tr('salawat_reminder_hint')),
                  value: s.salawatOn,
                  onChanged: (v) => s.setSalawat(on: v),
                ),
                if (s.salawatOn) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final m in kSalawatEvery)
                          ChoiceChip(
                            label: Text(context.tr('salawat_e$m')),
                            selected: s.salawatEvery == m,
                            onSelected: (_) => s.setSalawat(every: m),
                          ),
                      ],
                    ),
                  ),
                  SwitchListTile(
                    title: Text(context.tr('salawat_quiet')),
                    subtitle: Text(context.tr('salawat_quiet_hint')),
                    value: s.salawatQuietPrayers,
                    onChanged: (v) => s.setSalawat(quietPrayers: v),
                  ),
                  SwitchListTile(
                    title: Text(context.tr('salawat_friday')),
                    subtitle: Text(context.tr('salawat_friday_hint')),
                    value: s.salawatFriday,
                    onChanged: (v) => s.setSalawat(friday: v),
                  ),
                  ListTile(
                    leading: Icon(Icons.music_note, color: AppColors.primary),
                    title: Text(context.tr('salawat_sound')),
                    subtitle: Text(
                      AlertSoundsScreen.soundName(context, s.salawatSound),
                    ),
                    trailing: const GoChevron(),
                    onTap: () async {
                      final id = await AlertSoundsScreen.pickSound(
                        context,
                        s.salawatSound,
                      );
                      if (id != null) await s.setSalawat(sound: id);
                    },
                  ),
                ],
              ],
            ),
          ),

          // ---------- حديث اليوم ----------
          SectionTitle(context.tr('sec_daily'), icon: Icons.auto_stories),
          Card(
            child: _timeTile(
              context,
              icon: Icons.auto_stories,
              titleKey: 'daily_hadith_notif',
              subtitleKey: 'daily_hadith_notif_hint',
              on: s.dailyHadithOn,
              minute: s.dailyHadithMinute,
              onToggle: (v) => s.setExtras(dailyHadith: v),
              onTime: (m) => s.setExtras(dailyHadithAt: m),
            ),
          ),
          Card(
            child: _timeTile(
              context,
              icon: Icons.wb_sunny_outlined,
              titleKey: 'kahf_notif',
              subtitleKey: 'kahf_notif_hint',
              on: s.kahfOn,
              minute: s.kahfMinute,
              onToggle: (v) => s.setExtras(kahf: v),
              onTime: (m) => s.setExtras(kahfAt: m),
            ),
          ),
          if (s.hasKhatma)
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      Icons.notifications_active_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(context.tr('khatma_remind')),
                    subtitle: Text(context.tr('khatma_remind_hint')),
                    value: s.khatmaRemindOn,
                    onChanged: (v) => s.setExtras(khatmaRemind: v),
                  ),
                  if (s.khatmaRemindOn)
                    ListTile(
                      leading: Icon(Icons.schedule, color: AppColors.primary),
                      title: Text(context.tr('remind_time')),
                      trailing: Text(
                        context.time(
                          DateTime(
                            2000,
                            1,
                            1,
                            s.khatmaRemindMinute ~/ 60,
                            s.khatmaRemindMinute % 60,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () async {
                        final m = s.khatmaRemindMinute;
                        final t = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
                        );
                        if (t != null) {
                          await s.setExtras(
                            khatmaRemindAt: t.hour * 60 + t.minute,
                          );
                        }
                      },
                    ),
                ],
              ),
            ),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.volunteer_activism_outlined),
              title: Text(context.tr('dua_us_notif')),
              subtitle: Text(context.tr('dua_us_notif_hint')),
              value: s.duaForUsOn,
              onChanged: (v) => s.setExtras(duaForUs: v),
            ),
          ),
        ],
      ),
    );
  }
}

/// دعاء الركوب: إشعار لما يرتبط الموبايل ببلوتوث السيارة
class CarDuaCard extends StatefulWidget {
  const CarDuaCard({super.key});
  @override
  State<CarDuaCard> createState() => _CarDuaCardState();
}

class _CarDuaCardState extends State<CarDuaCard> {
  List<Map<String, Object?>> _devices = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ok = await SystemService.carAllowed();
    final list = ok
        ? await SystemService.carPaired()
        : const <Map<String, Object?>>[];
    if (!mounted) return;
    setState(() {
      _devices = list;
      _loaded = true;
    });
  }

  Future<void> _toggle(SettingsService s, bool v) async {
    if (!v) {
      await s.setCarDuaOn(false);
      return;
    }
    final denied = context.tr('car_dua_denied');
    final ok = await SystemService.carRequest();
    if (!mounted) return;
    if (!ok) {
      showSnack(context, denied);
      return;
    }
    await s.setCarDuaOn(true);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            key: const ValueKey('car_dua_switch'),
            secondary: const Icon(Icons.directions_car_outlined),
            title: Text(context.tr('car_dua_notif')),
            subtitle: Text(context.tr('car_dua_notif_hint')),
            value: s.carDuaOn,
            onChanged: (v) => _toggle(s, v),
          ),
          if (s.carDuaOn)
            SwitchListTile(
              key: const ValueKey('car_off_switch'),
              secondary: const Icon(Icons.local_parking_rounded),
              title: Text(context.tr('car_off_notif')),
              subtitle: Text(context.tr('car_off_notif_hint')),
              value: s.carOffOn,
              onChanged: s.setCarOffOn,
            ),
          if (s.carDuaOn && _loaded) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                context.tr(
                  _devices.isEmpty ? 'car_dua_no_devices' : 'car_dua_pick',
                ),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ),
            for (final d in _devices)
              CheckboxListTile(
                dense: true,
                title: Text('${d['name'] ?? ''}'),
                subtitle: d['car'] == true
                    ? Text(context.tr('car_dua_looks_car'))
                    : null,
                value: s.carDevices.contains('${d['address']}'),
                onChanged: (_) => s.toggleCarDevice('${d['address']}'),
              ),
          ],
        ],
      ),
    );
  }
}

/// وقت النوم: الاستغفار والصلاة على النبي ﷺ يسكتون من وقت النوم لحد ما
/// تمر شوية بعد إقامة الفجر. الأذان وتنبيهات الصلاة يبقون مثل ما هم.
class _SleepQuietCard extends StatelessWidget {
  const _SleepQuietCard();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    String time(int m) =>
        context.time(DateTime(2000, 1, 1, (m ~/ 60) % 24, m % 60));
    Future<int?> pick(int m) async {
      final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
      );
      return t == null ? null : t.hour * 60 + t.minute;
    }

    final fajr = PrayerService.forDate(
      DateTime.now(),
      s,
    ).times[PrayerName.fajr]!;
    final wake = s.sleepUntilFajr
        ? sleepWakeMinute(
            fajrMinute: fajr.hour * 60 + fajr.minute,
            iqamaAfter: s.iqamaAfter('fajr'),
            afterFajr: s.sleepAfterFajr,
          )
        : s.sleepTo;
    return Card(
      child: Column(
        children: [
          SwitchListTile(
            key: const Key('sleep_quiet'),
            secondary: Icon(Icons.bedtime_outlined, color: AppColors.primary),
            title: Text(context.tr('sleep_quiet')),
            subtitle: Text(context.tr('sleep_quiet_hint')),
            value: s.sleepQuietOn,
            onChanged: (v) => s.setSleepQuiet(on: v),
          ),
          if (s.sleepQuietOn) ...[
            ListTile(
              leading: Icon(Icons.nights_stay, color: AppColors.primary),
              title: Text(context.tr('sleep_from')),
              trailing: TextButton(
                key: const Key('sleep_from'),
                onPressed: () async {
                  final m = await pick(s.sleepFrom);
                  if (m != null) await s.setSleepQuiet(from: m);
                },
                child: Text(
                  time(s.sleepFrom),
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.wb_twilight, color: AppColors.primary),
              title: Text(context.tr('sleep_until')),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final m in const [15, 30, 45, 60])
                    ChoiceChip(
                      label: Text(
                        context.tr('sleep_until_fajr', {'n': context.num(m)}),
                      ),
                      selected: s.sleepUntilFajr && s.sleepAfterFajr == m,
                      onSelected: (_) =>
                          s.setSleepQuiet(untilFajr: true, afterFajr: m),
                    ),
                  ChoiceChip(
                    key: const Key('sleep_until_time'),
                    label: Text(
                      s.sleepUntilFajr
                          ? context.tr('sleep_until_time')
                          : time(s.sleepTo),
                    ),
                    selected: !s.sleepUntilFajr,
                    onSelected: (_) async {
                      final m = await pick(s.sleepTo);
                      if (m != null) {
                        await s.setSleepQuiet(untilFajr: false, to: m);
                      }
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                context.tr('sleep_today', {
                  'from': time(s.sleepFrom),
                  't': time(wake),
                }),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
