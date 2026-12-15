import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class TasbeehPhrase {
  final String key;
  final String text;
  const TasbeehPhrase(this.key, this.text);
}

/// لإضافة تسبيحة جديدة: زيد سطر هنا بمفتاح جديد (key) ما مستخدم قبل
const List<TasbeehPhrase> kTasbeeh = [
  TasbeehPhrase('subhan', 'سُبْحَانَ اللَّهِ'),
  TasbeehPhrase('hamd', 'الْحَمْدُ لِلَّهِ'),
  TasbeehPhrase('akbar', 'اللَّهُ أَكْبَرُ'),
  TasbeehPhrase('istighfar', 'أَسْتَغْفِرُ اللَّهَ'),
];

/// المسبحة الإلكترونية: العدد ينحفظ لكل تسبيحة
class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});
  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  int _selected = 0;

  TasbeehPhrase get _phrase => kTasbeeh[_selected];

  void _count(SettingsService s) {
    final next = s.tasbeehCount(_phrase.key) + 1;
    if (next % 33 == 0) {
      HapticFeedback.heavyImpact(); // اهتزاز أقوى كل ٣٣
    } else {
      HapticFeedback.selectionClick();
    }
    s.setTasbeehCount(_phrase.key, next);
  }

  Future<void> _reset(SettingsService s) async {
    final ok = await confirmAction(
      context,
      title: context.tr('tasbeeh_reset_title'),
      message: context.tr('tasbeeh_reset_message', {'name': _phrase.text}),
      confirmLabel: context.tr('tasbeeh_reset_confirm'),
    );
    if (!ok) return;
    await s.setTasbeehCount(_phrase.key, 0);
    if (mounted) showSnack(context, context.tr('tasbeeh_reset_done'));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final count = s.tasbeehCount(_phrase.key);
    final total = kTasbeeh.fold<int>(0, (a, p) => a + s.tasbeehCount(p.key));
    final size = MediaQuery.of(context).size;
    final circle = (size.width * 0.62).clamp(200.0, 320.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tasbeeh_title')),
        actions: [
          IconButton(
            tooltip: context.tr('tasbeeh_reset'),
            icon: const Icon(Icons.restart_alt),
            onPressed: () => _reset(s),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < kTasbeeh.length; i++)
                ChoiceChip(
                  label: Text(
                    kTasbeeh[i].text,
                    style: TextStyle(
                      fontFamily: AppTheme.duaFont,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: i == _selected
                          ? AppColors.white
                          : AppColors.primary,
                    ),
                  ),
                  selected: i == _selected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.white,
                  showCheckmark: false,
                  side: const BorderSide(color: AppColors.accent),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  onSelected: (_) => setState(() => _selected = i),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            _phrase.text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 36,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Semantics(
              button: true,
              label: context.tr('tasbeeh_tap_label'),
              child: GestureDetector(
                onTap: () => _count(s),
                child: Container(
                  width: circle,
                  height: circle,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [AppColors.primaryMid, AppColors.primary],
                    ),
                    border: Border.all(color: AppColors.accent, width: 6),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x44000000),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.num(count),
                        style: const TextStyle(
                          fontSize: 72,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                      Text(
                        context.tr('tasbeeh_tap_here'),
                        style: const TextStyle(
                          fontSize: 19,
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final p in kTasbeeh)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Text(
                            p.text,
                            style: const TextStyle(
                              fontFamily: AppTheme.duaFont,
                              fontSize: 20,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            context.num(s.tasbeehCount(p.key)),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Divider(),
                  Row(
                    children: [
                      Text(
                        context.tr('tasbeeh_total'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        context.num(total),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
