import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../l10n/strings.dart';
import '../../services/azkar_audio.dart';
import '../../services/dhikr_voice.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';

/// نص قصير يبيّن الصوت المختار حالياً
String dhikrVoiceLabel(BuildContext context, SettingsService s) {
  final deep = s.dhikrTtsPitch < 0.95;
  final base = s.dhikrTtsVoice.isEmpty
      ? context.tr('dhikr_voice_default')
      : context.tr('dhikr_voice_chosen');
  return deep ? '$base · ${context.tr('dhikr_voice_deep')}' : base;
}

/// اختيار صوت قارئ الأذكار: أصوات الموبايل العربية، وطبقة عادية أو أعمق.
Future<void> showDhikrVoiceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => const _DhikrVoiceSheet(),
  );
}

class _DhikrVoiceSheet extends StatefulWidget {
  const _DhikrVoiceSheet();

  @override
  State<_DhikrVoiceSheet> createState() => _DhikrVoiceSheetState();
}

class _DhikrVoiceSheetState extends State<_DhikrVoiceSheet> {
  List<TtsVoice>? _voices;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _voices = const [];
    } else {
      DhikrVoice.arabicVoices().then((v) {
        if (mounted) setState(() => _voices = v);
      });
    }
  }

  @override
  void dispose() {
    DhikrVoice.stop();
    super.dispose();
  }

  Future<void> _try(SettingsService s, String voice) async {
    await DhikrVoice.speak(
      context.tr('dhikr_voice_sample'),
      voice: voice,
      pitch: s.dhikrTtsPitch,
    );
  }

  String _name(BuildContext context, TtsVoice v, int i) {
    final g = v.gender;
    final n = context.tr('dhikr_voice_n').replaceAll('{n}', '${i + 1}');
    if (g == null) return '$n (${v.locale})';
    return '$n · ${context.tr(g == 'male' ? 'dhikr_voice_male' : 'dhikr_voice_female')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final voices = _voices;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                context.tr('dhikr_voice_pick'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            // أحمد ٣١ ك١: «الاثنين»: صوتين مسجّلين يختار بيناتهم، والأصل صوت الهاتف
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Text(
                context.tr('azkar_voice_title'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            RadioGroup<String>(
              groupValue: s.azkarVoice,
              onChanged: (x) {
                if (x != null) s.setAzkarVoice(x);
              },
              child: Column(
                children: [
                  for (final (v, k) in const [
                    ('device', 'azkar_voice_device'),
                    ('jumah', 'azkar_voice_jumah'),
                    ('afasy', 'azkar_voice_afasy'),
                  ])
                    RadioListTile<String>(
                      key: ValueKey('azkar_voice_$v'),
                      value: v,
                      title: Text(context.tr(k)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                context.tr('azkar_voice_hint'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const _SavedAzkarAudio(),
            const Divider(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                context.tr('dhikr_voice_hint'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (recordedDuaCount() > 0)
              SwitchListTile(
                key: const ValueKey('dhikr_recordings'),
                title: Text(context.tr('dhikr_rec_title')),
                subtitle: Text(
                  context.tr('dhikr_rec_hint', {'n': recordedDuaCount()}),
                ),
                value: s.dhikrRecordings,
                onChanged: (v) => s.setDhikrTts(recordings: v),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: SegmentedButton<bool>(
                key: const ValueKey('dhikr_pitch'),
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(context.tr('dhikr_voice_normal')),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(context.tr('dhikr_voice_deep')),
                  ),
                ],
                selected: {s.dhikrTtsPitch < 0.95},
                onSelectionChanged: (v) =>
                    s.setDhikrTts(pitch: v.first ? 0.8 : 1.0),
              ),
            ),
            const Divider(height: 16),
            _tile(
              context,
              s,
              key: 'dhikr_voice_default',
              title: context.tr('dhikr_voice_default'),
              voice: '',
            ),
            if (voices == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (var i = 0; i < voices.length; i++)
                _tile(
                  context,
                  s,
                  key: 'dhikr_voice_$i',
                  title: _name(context, voices[i], i),
                  voice: voices[i].name,
                ),
            if (voices != null && voices.length <= 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  context.tr('dhikr_voice_more'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    SettingsService s, {
    required String key,
    required String title,
    required String voice,
  }) {
    final chosen = s.dhikrTtsVoice == voice;
    return ListTile(
      key: ValueKey(key),
      leading: Icon(
        chosen ? Icons.check_circle : Icons.record_voice_over_outlined,
        color: chosen ? AppColors.accent : AppColors.primaryMid,
      ),
      title: Text(title),
      trailing: IconButton(
        tooltip: context.tr('preview_sound'),
        icon: const Icon(Icons.play_circle_outline),
        onPressed: () => _try(s, voice),
      ),
      onTap: () => s.setDhikrTts(voice: voice),
    );
  }
}

/// حذف تسجيلات الأذكار المحفوظة (محمد جمعة والعفاسي) بضغطتين
class _SavedAzkarAudio extends StatefulWidget {
  const _SavedAzkarAudio();

  @override
  State<_SavedAzkarAudio> createState() => _SavedAzkarAudioState();
}

class _SavedAzkarAudioState extends State<_SavedAzkarAudio> {
  double _mb = 0;
  bool _arm = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (kIsWeb) return;
    final a = await AzkarAudio.savedMb('jumah');
    final b = await AzkarAudio.savedMb('afasy');
    if (mounted) setState(() => _mb = a + b);
  }

  @override
  Widget build(BuildContext context) {
    if (_mb < 0.05) return const SizedBox.shrink();
    return ListTile(
      key: const ValueKey('azkar_saved_delete'),
      leading: Icon(
        Icons.delete_outline_rounded,
        color: _arm ? Colors.red.shade400 : AppColors.textSoft,
      ),
      title: Text(
        context.tr(_arm ? 'azkar_delete_again' : 'azkar_saved_delete', {
          'mb': context.num(_mb.ceil()),
        }),
      ),
      onTap: () async {
        if (!_arm) {
          setState(() => _arm = true);
          return;
        }
        await DhikrVoice.stop();
        await AzkarAudio.deleteAll('jumah');
        await AzkarAudio.deleteAll('afasy');
        _arm = false;
        await _load();
      },
    );
  }
}
