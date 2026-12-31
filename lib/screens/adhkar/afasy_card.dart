import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/azkar_audio.dart';
import '../../services/dhikr_voice.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// أذكار الصباح أو المساء كاملة بصوت الشيخ مشاري العفاسي (IslamHouse).
/// شروطهم بإذنهم المكتوب (٢٤ ك١ ٢٠٢٦): الصوت كما هو بلا تقطيع ولا مزج،
/// واسم القارئ و«المصدر: IslamHouse.com» ويا رابط الصفحة، ومجاني.
/// ينزل الملف بس لما يضغط، وبعدها يشتغل بلا نت، وينحذف بضغطتين.
class AfasyCard extends StatefulWidget {
  const AfasyCard({super.key, required this.evening});
  final bool evening;

  @override
  State<AfasyCard> createState() => _AfasyCardState();
}

class _AfasyCardState extends State<AfasyCard> {
  File? _file;
  bool _armDelete = false;

  String get _url =>
      widget.evening ? AzkarAudio.afasyEveningUrl : AzkarAudio.afasyMorningUrl;
  String get _page => widget.evening
      ? AzkarAudio.afasyEveningPage
      : AzkarAudio.afasyMorningPage;
  double get _mb =>
      widget.evening ? AzkarAudio.afasyEveningMb : AzkarAudio.afasyMorningMb;
  String get _key => 'afasy_${widget.evening ? 'evening' : 'morning'}';

  @override
  void initState() {
    super.initState();
    AzkarAudio.saved('afasy', _url).then((f) {
      if (mounted) setState(() => _file = f);
    });
  }

  Future<void> _download() async {
    final f = await AzkarAudio.download('afasy', _url);
    if (!mounted) return;
    if (f == null) {
      showSnack(context, context.tr('net_error'));
      return;
    }
    setState(() => _file = f);
  }

  Future<void> _play() async {
    final f = _file;
    if (f == null) return;
    if (DhikrVoice.playing.value == _key) {
      await DhikrVoice.stop();
      return;
    }
    await DhikrVoice.playRecording(f.path, _key, title: 'مشاري العفاسي');
  }

  Future<void> _delete() async {
    if (!_armDelete) {
      setState(() => _armDelete = true);
      showSnack(context, context.tr('azkar_delete_again'));
      return;
    }
    await DhikrVoice.stop();
    await _file?.delete();
    if (mounted) {
      setState(() {
        _file = null;
        _armDelete = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const ValueKey('afasy_card'),
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('azkar_afasy_listen'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            ValueListenableBuilder<Map<String, double>>(
              valueListenable: AzkarAudio.progress,
              builder: (context, prog, _) {
                final p = prog[_url];
                if (p != null) {
                  return LinearProgressIndicator(value: p > 0 ? p : null);
                }
                if (_file == null) {
                  return FilledButton.icon(
                    key: const ValueKey('afasy_download'),
                    onPressed: _download,
                    icon: const Icon(Icons.download_rounded),
                    label: Text(
                      context.tr('azkar_download', {
                        'mb': context.num(_mb.round()),
                      }),
                    ),
                  );
                }
                return Row(
                  children: [
                    Expanded(
                      child: ValueListenableBuilder<String?>(
                        valueListenable: DhikrVoice.playing,
                        builder: (context, now, _) {
                          final on = now == _key;
                          return FilledButton.icon(
                            key: const ValueKey('afasy_play'),
                            onPressed: _play,
                            icon: Icon(
                              on
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(
                              context.tr(on ? 'dhikr_stop' : 'dhikr_play'),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      key: const ValueKey('afasy_delete'),
                      tooltip: context.tr('azkar_delete_again'),
                      onPressed: _delete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: _armDelete
                            ? Colors.red.shade400
                            : AppColors.textSoft,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: () => ShareService.openUrl(_page),
              child: Text(
                'القارئ: مشاري بن راشد العفاسي — المصدر: IslamHouse.com',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.primaryMid,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
