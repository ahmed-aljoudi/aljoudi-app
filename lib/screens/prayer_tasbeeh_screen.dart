import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../l10n/strings.dart';
import '../services/feel_service.dart';
import '../services/settings_service.dart';
import '../services/share_service.dart';
import '../widgets/tasbeeh_looks.dart';
import '../theme/app_theme.dart';
import 'tasbeeh_screen.dart';
import '../widgets/app_bar.dart';
import '../widgets/mini_player.dart';

/// خطوة وحدة من التسبيح: النص وعدده
class TasbeehStep {
  final String text;
  final int count;
  const TasbeehStep(this.text, this.count);
}

/// صفة من صفات التسبيح بعد الصلاة، كما وردت بالحديث
class TasbeehForm {
  final String id;
  final String labelKey;
  final String source;
  final List<TasbeehStep> steps;
  const TasbeehForm(this.id, this.labelKey, this.source, this.steps);
}

const _subhan = 'سُبْحَانَ اللَّهِ';
const _hamd = 'الْحَمْدُ لِلَّهِ';
const _akbar = 'اللَّهُ أَكْبَرُ';
const _laIlah = 'لَا إِلَهَ إِلَّا اللَّهُ';
const _tahlil =
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ';

/// الصفات الأربع. الأولى هي الافتراضية.
const List<TasbeehForm> kPrayerTasbeehForms = [
  TasbeehForm('f33', 'ptas_form_33', 'رواه مسلم (٥٩٧) عن أبي هريرة', [
    TasbeehStep(_subhan, 33),
    TasbeehStep(_hamd, 33),
    TasbeehStep(_akbar, 33),
    TasbeehStep(_tahlil, 1),
  ]),
  TasbeehForm('f34', 'ptas_form_34', 'رواه مسلم (٥٩٦) عن كعب بن عجرة', [
    TasbeehStep(_subhan, 33),
    TasbeehStep(_hamd, 33),
    TasbeehStep(_akbar, 34),
  ]),
  TasbeehForm(
    'f10',
    'ptas_form_10',
    'رواه البخاري (٦٣٢٩) عن أبي هريرة، وأبو داود (٥٠٦٥) والترمذي (٣٤١٠) عن عبد الله بن عمرو، وصحّحه الألباني',
    [TasbeehStep(_subhan, 10), TasbeehStep(_hamd, 10), TasbeehStep(_akbar, 10)],
  ),
  // أحمد ٢٦ ك١: «ضيفهن» (طريقة رابعة اختيارية، ويا دليلها)
  TasbeehForm(
    'f25',
    'ptas_form_25',
    'رواه النسائي (١٣٥٠) عن زيد بن ثابت و(١٣٥١) عن ابن عمر: «فاجعلوها خمسًا وعشرين واجعلوا فيها التهليل»، وحسّنه دار السلام',
    [
      TasbeehStep(_subhan, 25),
      TasbeehStep(_hamd, 25),
      TasbeehStep(_akbar, 25),
      TasbeehStep(_laIlah, 25),
    ],
  ),
];

/// تسبيح بعد الصلاة خطوة خطوة: كل ذكر بعدّاده، ولما يكمل ينتقل للي بعده.
class PrayerTasbeehScreen extends StatefulWidget {
  const PrayerTasbeehScreen({super.key});
  @override
  State<PrayerTasbeehScreen> createState() => _PrayerTasbeehScreenState();
}

class _PrayerTasbeehScreenState extends State<PrayerTasbeehScreen> {
  TasbeehForm _form = kPrayerTasbeehForms.first;
  int _step = 0;
  int _count = 0;

  bool get _done => _step >= _form.steps.length;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _tap(SettingsService s) {
    if (_done) return;
    final step = _form.steps[_step];
    final next = _count + 1;
    if (next >= step.count) {
      FeelService.pulse(s.tasbeehHaptic);
    } else {
      FeelService.tick(s.tasbeehHaptic);
    }
    if (s.beadSound != 'off') {
      FeelService.click(s.beadSound, s.soundsVolume);
    }
    setState(() {
      if (next >= step.count) {
        _step++;
        _count = 0;
      } else {
        _count = next;
      }
    });
  }

  void _restart() => setState(() {
    _step = 0;
    _count = 0;
  });

  void _choose(TasbeehForm f) => setState(() {
    _form = f;
    _step = 0;
    _count = 0;
  });

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final size = MediaQuery.of(context).size;
    final circle = (size.width * 0.58).clamp(190.0, 290.0);
    final steps = _form.steps;
    final step = _done ? null : steps[_step];
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr('ptas_title')),
        actions: [
          IconButton(
            tooltip: context.tr('tasbeeh_feel_title'),
            icon: const Icon(Icons.tune),
            onPressed: () => showTasbeehFeelSheet(context),
          ),
          IconButton(
            tooltip: context.tr('ptas_restart'),
            icon: const Icon(Icons.restart_alt),
            onPressed: _restart,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in kPrayerTasbeehForms)
                ChoiceChip(
                  label: Text(context.tr(f.labelKey)),
                  selected: f.id == _form.id,
                  showCheckmark: false,
                  onSelected: (_) => _choose(f),
                ),
            ],
          ),
          const SizedBox(height: 14),
          // الجرار ثلاث (تسبيح وتحميد وتكبير)؛ صفة الـ٢٥ بيها تهليل فتبين بالشريط
          if (s.tasbeehLook == 'jars' && _form.id != 'f25') ...[
            TasbeehJars(
              counts: [
                for (var i = 0; i < 3; i++)
                  i < _step ? steps[i].count : (i == _step ? _count : 0),
              ],
              targets: [for (var i = 0; i < 3; i++) steps[i].count],
              labels: [
                context.tr('jar_subhan'),
                context.tr('jar_hamd'),
                context.tr('jar_akbar'),
              ],
              colors: const [
                Color(0xFF6FB7A8),
                Color(0xFFE2B45C),
                Color(0xFFD98C9A),
              ],
              active: _step,
            ),
            const SizedBox(height: 12),
          ] else
            // شريط الخطوات
            Row(
              children: [
                for (var i = 0; i < steps.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: i < _step
                            ? AppColors.primary
                            : i == _step
                            ? AppColors.accent
                            : AppColors.accentSoft,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(height: 8),
          Text(
            _done
                ? context.tr('ptas_done')
                : context.tr('ptas_step', {
                    'n': context.num(_step + 1),
                    'total': context.num(steps.length),
                  }),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, color: AppColors.textSoft),
          ),
          const SizedBox(height: 10),
          if (step != null)
            Text(
              step.text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.duaFont,
                fontSize: step.count == 1 ? 24 : 36,
                height: 1.7,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          if (step != null && step.count == 1)
            Text(
              context.tr('ptas_complete_hundred'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.accent),
            ),
          const SizedBox(height: 16),
          Center(
            child: Semantics(
              button: true,
              label: context.tr('tasbeeh_tap_label'),
              child: GestureDetector(
                key: const ValueKey('ptas_circle'),
                onTap: () => _done ? _restart() : _tap(s),
                child: SizedBox(
                  width: circle + 18,
                  height: circle + 18,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: step == null ? 1 : _count / step.count,
                          strokeWidth: 7,
                          backgroundColor: AppColors.accentSoft,
                          color: AppColors.accent,
                        ),
                      ),
                      Container(
                        width: circle,
                        height: circle,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [AppColors.primaryMid, AppColors.primary],
                          ),
                          border: Border.all(color: AppColors.accent, width: 5),
                        ),
                        child: step == null
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.accent,
                                    size: 72,
                                  ),
                                  Text(
                                    context.tr('ptas_again'),
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: AppColors.onColorSoft,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    context.num(_count),
                                    style: TextStyle(
                                      fontSize: 68,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                  Text(
                                    context.tr('adhkar_counter', {
                                      'count': context.num(_count),
                                      'total': context.num(step.count),
                                    }),
                                    style: TextStyle(
                                      fontSize: 17,
                                      color: AppColors.onColorSoft,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('ptas_source', {'src': _form.source}),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSoft),
          ),
          if (_done) ...[
            const SizedBox(height: 10),
            Text(
              context.tr('ptas_taqabbal'),
              key: const Key('ptas_taqabbal'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.duaFont,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            Center(
              child: TextButton.icon(
                key: const Key('ptas_share'),
                icon: const Icon(Icons.share_rounded),
                label: Text(context.tr('ptas_share')),
                onPressed: () => ShareService.shareText(
                  context,
                  '${context.tr('ptas_taqabbal')}\n\n'
                  '${steps.map((e) => '${e.text} (${e.count})').join('\n')}',
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('ptas_virtue'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.primaryMid),
            ),
          ],
        ],
      ),
    );
  }
}
