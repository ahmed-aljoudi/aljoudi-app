import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/settings_service.dart';
import '../../services/tarteel_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// اختيار طريقة التسميع بالصوت: خدمة الموبايل (الأساس)، أو نموذج ترتيل
/// يشتغل على الموبايل نفسه بدون نت (ينزل مرة وحدة إذا الشخص يريده).
class ReciteEngineScreen extends StatefulWidget {
  const ReciteEngineScreen({super.key});

  @override
  State<ReciteEngineScreen> createState() => _ReciteEngineScreenState();
}

class _ReciteEngineScreenState extends State<ReciteEngineScreen> {
  final Map<String, bool> _ready = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    for (final m in TarteelModels.all) {
      final r = await TarteelModels.isReady(m);
      if (!mounted) return;
      setState(() => _ready[m.id] = r);
    }
  }

  Future<void> _download(TarteelModel m) async {
    setState(() => _error = null);
    final s = AppScope.read(context);
    final err = await TarteelModels.download(m);
    if (!mounted) return;
    await _check();
    if (!mounted) return;
    if (err == null) {
      await s.setReciteEngine('tarteel', model: m.id);
    } else if (err != 'cancel') {
      setState(
        () => _error = err == 'check' ? 'tarteel_err_check' : 'tarteel_err_net',
      );
    }
  }

  Future<void> _delete(TarteelModel m) async {
    final ok = await confirmDanger(
      context,
      titleKey: 'tarteel_delete_title',
      messageKey: 'tarteel_delete_msg',
    );
    if (!ok || !mounted) return;
    final s = AppScope.read(context);
    await TarteelModels.delete(m);
    // إذا مسح الملف المختار، نرجع لخدمة الموبايل
    if (s.reciteEngine == 'tarteel' && s.tarteelModel == m.id) {
      final other = TarteelModels.all.where((x) => x.id != m.id).firstOrNull;
      if (other != null && await TarteelModels.isReady(other)) {
        await s.setReciteEngine('tarteel', model: other.id);
      } else {
        await s.setReciteEngine('google');
      }
    }
    await _check();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final tarteel = s.reciteEngine == 'tarteel';
    final chosen = TarteelModels.byId(s.tarteelModel);
    final chosenReady = _ready[chosen.id] ?? false;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('tarteel_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
        children: [
          Text(
            context.tr('tarteel_intro'),
            style: TextStyle(
              fontSize: 15,
              height: 1.6,
              color: AppColors.textSoft,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: RadioGroup<String>(
              groupValue: tarteel ? 'tarteel' : 'google',
              onChanged: (v) => s.setReciteEngine(v ?? 'google'),
              child: Column(
                children: [
                  RadioListTile<String>(
                    key: const Key('engine_google'),
                    value: 'google',
                    title: Text(context.tr('tarteel_engine_google')),
                    subtitle: Text(context.tr('tarteel_engine_google_hint')),
                  ),
                  const Divider(height: 1),
                  RadioListTile<String>(
                    key: const Key('engine_tarteel'),
                    value: 'tarteel',
                    title: Text(context.tr('tarteel_engine_tarteel')),
                    subtitle: Text(context.tr('tarteel_engine_tarteel_hint')),
                  ),
                ],
              ),
            ),
          ),
          if (tarteel && !chosenReady)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
              child: Text(
                context.tr('tarteel_not_ready'),
                key: const Key('tarteel_not_ready'),
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          SectionTitle(
            context.tr('tarteel_models'),
            icon: Icons.download_for_offline_outlined,
          ),
          for (final m in TarteelModels.all)
            _ModelCard(
              model: m,
              ready: _ready[m.id] ?? false,
              selected: tarteel && s.tarteelModel == m.id,
              onDownload: () => _download(m),
              onUse: () => s.setReciteEngine('tarteel', model: m.id),
              onDelete: () => _delete(m),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                context.tr(_error!),
                key: const Key('tarteel_error'),
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            context.tr('tarteel_wifi'),
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
          const SizedBox(height: 14),
          Text(
            context.tr('tarteel_credit'),
            key: const Key('tarteel_credit'),
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({
    required this.model,
    required this.ready,
    required this.selected,
    required this.onDownload,
    required this.onUse,
    required this.onDelete,
  });
  final TarteelModel model;
  final bool ready;
  final bool selected;
  final VoidCallback onDownload;
  final VoidCallback onUse;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final mb = context.num(model.megabytes.round());
    return Card(
      key: Key('tarteel_${model.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: ValueListenableBuilder<Map<String, double>>(
          valueListenable: TarteelModels.progress,
          builder: (context, prog, _) {
            final p = prog[model.id];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(model.nameKey, {'mb': mb}),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (selected && ready)
                      Icon(Icons.check_circle, color: AppColors.primary),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(model.hintKey),
                  style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                ),
                const SizedBox(height: 10),
                if (p != null) ...[
                  LinearProgressIndicator(value: p),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('tarteel_downloading', {
                            'p': context.num((p * 100).round()),
                          }),
                        ),
                      ),
                      TextButton(
                        key: Key('tarteel_cancel_${model.id}'),
                        onPressed: () => TarteelModels.cancel(model),
                        child: Text(context.tr('tarteel_cancel')),
                      ),
                    ],
                  ),
                ] else if (!ready)
                  FilledButton.icon(
                    key: Key('tarteel_download_${model.id}'),
                    icon: const Icon(Icons.download),
                    label: Text(context.tr('tarteel_download', {'mb': mb})),
                    onPressed: onDownload,
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: selected
                            ? Text(
                                context.tr('tarteel_in_use'),
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : OutlinedButton(
                                key: Key('tarteel_use_${model.id}'),
                                onPressed: onUse,
                                child: Text(context.tr('tarteel_use')),
                              ),
                      ),
                      IconButton(
                        key: Key('tarteel_delete_${model.id}'),
                        tooltip: context.tr('tarteel_delete_title'),
                        icon: const Icon(Icons.delete_outline),
                        onPressed: onDelete,
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
