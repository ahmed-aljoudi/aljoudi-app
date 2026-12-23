import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../settings_screen.dart' show pickOption;
import 'alert_sounds_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// تنبيه الإقامة: اختياري، وكل صلاة تحدد بعد كم دقيقة من الأذان
class IqamaScreen extends StatelessWidget {
  const IqamaScreen({super.key});

  static const List<int> _choices = [5, 10, 15, 20, 25, 30, 40, 45];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('iqama_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
            child: Text(
              context.tr('iqama_intro'),
              style: TextStyle(fontSize: 16, color: AppColors.textSoft),
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: Icon(Icons.groups_rounded, color: AppColors.primary),
              title: Text(
                context.tr('iqama_switch'),
                style: const TextStyle(fontSize: 19),
              ),
              value: s.iqamaOn,
              onChanged: s.setIqamaOn,
            ),
          ),
          if (s.iqamaOn) ...[
            Card(
              child: Column(
                children: [
                  for (final p in PrayerName.values)
                    if (p.isPrayer)
                      ListTile(
                        leading: Icon(
                          Icons.schedule_rounded,
                          color: AppColors.primaryMid,
                        ),
                        title: Text(
                          context.prayer(p),
                          style: const TextStyle(fontSize: 19),
                        ),
                        subtitle: Text(
                          context.tr('iqama_after_n', {
                            'n': context.num(s.iqamaAfter(p.key)),
                          }),
                        ),
                        trailing: const GoChevron(),
                        onTap: () async {
                          final i = await pickOption(
                            context,
                            context.prayer(p),
                            [
                              for (final o in _choices)
                                context.tr('iqama_after_n', {
                                  'n': context.num(o),
                                }),
                            ],
                            _choices.indexOf(s.iqamaAfter(p.key)),
                          );
                          if (i != null) {
                            await s.setIqamaMinutes(p.key, _choices[i]);
                          }
                        },
                      ),
                ],
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.music_note_rounded,
                  color: AppColors.primary,
                ),
                title: Text(
                  context.tr('iqama_sound'),
                  style: const TextStyle(fontSize: 19),
                ),
                subtitle: Text(
                  AlertSoundsScreen.soundName(context, s.iqamaSound),
                ),
                trailing: const GoChevron(),
                onTap: () async {
                  final id = await AlertSoundsScreen.pickSound(
                    context,
                    s.iqamaSound,
                  );
                  if (id != null) await s.setIqamaSound(id);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
