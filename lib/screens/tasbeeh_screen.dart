import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../l10n/strings.dart';
import '../services/feel_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'prayer_tasbeeh_screen.dart';
import '../widgets/tasbeeh_looks.dart';

class TasbeehPhrase {
  final String key;
  final String text;

  /// العدد الوارد بالحديث إذا ذكر عدداً، وللتسبيحة الخاصة: هدف المستخدم
  final int? count;

  /// المصدر (عربي دائماً مثل نص الذكر)
  final String? source;

  /// تسبيحة كتبها المستخدم بنفسه (هدفها خاص بيها)
  final bool custom;
  const TasbeehPhrase(
    this.key,
    this.text, {
    this.count,
    this.source,
    this.custom = false,
  });

  factory TasbeehPhrase.fromCustom(CustomTasbeeh c) =>
      TasbeehPhrase(c.key, c.text, count: c.target, custom: true);
}

/// لإضافة تسبيحة جديدة: زيد سطر هنا بمفتاح جديد (key) ما مستخدم قبل.
/// كلها بألفاظ صحيحة ثابتة ويا مصدرها، والعدد بس إذا الحديث ذكر عدد.
/// أول خمسة تبين جاهزة بالشاشة، والباقي بـ«تسبيحات أكثر».
const List<TasbeehPhrase> kTasbeeh = [
  TasbeehPhrase(
    'subhan',
    'سُبْحَانَ اللَّهِ',
    count: 33,
    source: 'بعد كل صلاة ٣٣ مرة. رواه مسلم (٥٩٧)',
  ),
  TasbeehPhrase(
    'hamd',
    'الْحَمْدُ لِلَّهِ',
    count: 33,
    source: 'بعد كل صلاة ٣٣ مرة. رواه مسلم (٥٩٧)',
  ),
  TasbeehPhrase(
    'akbar',
    'اللَّهُ أَكْبَرُ',
    count: 33,
    source: 'بعد كل صلاة ٣٣ مرة. رواه مسلم (٥٩٧)',
  ),
  TasbeehPhrase(
    'istighfar',
    'أَسْتَغْفِرُ اللَّهَ',
    count: 3,
    source: 'بعد كل صلاة ٣ مرات. رواه مسلم (٥٩١)',
  ),
  TasbeehPhrase(
    'salawat',
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
    source: 'من صلّى عليّ واحدة صلّى الله عليه بها عشراً. رواه مسلم (٤٠٨)',
  ),
  TasbeehPhrase(
    'tahlil',
    'لَا إِلَهَ إِلَّا اللَّهُ',
    source:
        'أفضل الذكر لا إله إلا الله. رواه الترمذي (٣٣٨٣) وابن ماجه (٣٨٠٠)، وحسّنه الألباني',
  ),
  TasbeehPhrase(
    'subhan_bihamdihi',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    count: 100,
    source:
        'مئة مرة باليوم تُحطّ خطاياه وإن كانت مثل زبد البحر. رواه البخاري (٦٤٠٥) ومسلم (٢٦٩١)',
  ),
  TasbeehPhrase(
    'subhan_azim',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    source:
        'كلمتان خفيفتان على اللسان ثقيلتان في الميزان. رواه البخاري (٦٤٠٦) ومسلم (٢٦٩٤)',
  ),
  TasbeehPhrase(
    'hawqala',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    source: 'كنز من كنوز الجنة. رواه البخاري (٤٢٠٥) ومسلم (٢٧٠٤)',
  ),
  TasbeehPhrase(
    'baqiyat',
    'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
    source: 'أحبّ الكلام إلى الله أربع. رواه مسلم (٢١٣٧)',
  ),
  TasbeehPhrase(
    'tahlil_full',
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
    count: 100,
    source:
        'مئة مرة باليوم كانت له عدل عشر رقاب. رواه البخاري (٣٢٩٣) ومسلم (٢٦٩١)',
  ),
  TasbeehPhrase(
    'istighfar_tawba',
    'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
    count: 100,
    source:
        'كان النبي ﷺ يستغفر ويتوب باليوم مئة مرة. رواه مسلم (٢٧٠٢)، وأصله في البخاري (٦٣٠٧)',
  ),
  TasbeehPhrase(
    'subhan_adada',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ',
    count: 3,
    source: '٣ مرات. رواه مسلم (٢٧٢٦)',
  ),
  TasbeehPhrase(
    'takbir_kabira',
    'اللَّهُ أَكْبَرُ كَبِيرًا، وَالْحَمْدُ لِلَّهِ كَثِيرًا، وَسُبْحَانَ اللَّهِ بُكْرَةً وَأَصِيلًا',
    source: 'عجبت لها، فُتحت لها أبواب السماء. رواه مسلم (٦٠١)',
  ),
  TasbeehPhrase(
    'yunus',
    'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
    source:
        'دعوة ذي النون، لم يدعُ بها مسلم في شيء إلا استجاب الله له. رواه الترمذي (٣٥٠٥)، وصحّحه الألباني',
  ),
];

/// كم تسبيحة تبين جاهزة فوك بالشاشة (الباقي بـ«تسبيحات أكثر»)
const int kTasbeehQuick = 5;

/// أهداف العدّ الجاهزة
const List<int> kTasbeehTargets = [33, 99, 100, 1000];

/// كل التسبيحات: الواردة ثم اللي كتبها المستخدم
List<TasbeehPhrase> allTasbeeh(SettingsService s) => [
  ...kTasbeeh,
  for (final c in s.tasbeehCustom) TasbeehPhrase.fromCustom(c),
];

/// الهدف: للتسبيحة الخاصة عددها هي، وللباقي الهدف اللي اختاره المستخدم
int tasbeehTargetFor(SettingsService s, TasbeehPhrase p) =>
    p.custom ? (p.count ?? s.tasbeehTarget) : s.tasbeehTarget;

/// يحوّل الأرقام العربية والفارسية لأرقام عادية
int? parseAnyDigits(String raw) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final ch in raw.trim().split('')) {
    final i = ar.indexOf(ch);
    final j = fa.indexOf(ch);
    b.write(i >= 0 ? '$i' : (j >= 0 ? '$j' : ch));
  }
  return int.tryParse(b.toString());
}

/// المسبحة الإلكترونية: العدد ينحفظ لكل تسبيحة.
/// كل الإحساس اختياري: الاهتزاز وقوته، صوت الحبّة، الهدف، والعدّ بدون نظر.
/// ويكدر المستخدم يكتب تسبيحة من عنده بالعدد اللي يريده.
class TasbeehScreen extends StatefulWidget {
  /// التسبيحة اللي تنفتح أول (مثلاً من تذكير الصلاة على النبي ﷺ)
  final String? initialKey;
  const TasbeehScreen({super.key, this.initialKey});
  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  late String _key = widget.initialKey ?? kTasbeeh.first.key;
  final _beads = GlobalKey<_BeadStringState>();

  TasbeehPhrase _phraseOf(SettingsService s) => allTasbeeh(
    s,
  ).firstWhere((p) => p.key == _key, orElse: () => kTasbeeh.first);

  void _count(SettingsService s) {
    final p = _phraseOf(s);
    tasbeehCount(s, p.key, target: tasbeehTargetFor(s, p));
    _beads.currentState?.slide();
  }

  Future<void> _reset(SettingsService s) async {
    final p = _phraseOf(s);
    final ok = await confirmAction(
      context,
      title: context.tr('tasbeeh_reset_title'),
      message: context.tr('tasbeeh_reset_message', {'name': p.text}),
      confirmLabel: context.tr('tasbeeh_reset_confirm'),
    );
    if (!ok) return;
    await s.setTasbeehCount(p.key, 0);
    if (mounted) showSnack(context, context.tr('tasbeeh_reset_done'));
  }

  Future<void> _delete(SettingsService s, TasbeehPhrase p) async {
    final ok = await confirmAction(
      context,
      title: context.tr('tasbeeh_delete_title'),
      message: context.tr('tasbeeh_delete_message', {'name': p.text}),
      confirmLabel: context.tr('tasbeeh_delete_confirm'),
    );
    if (!ok) return;
    await s.removeCustomTasbeeh(p.key.substring('custom_'.length));
    if (!mounted) return;
    setState(() => _key = kTasbeeh.first.key);
    showSnack(context, context.tr('tasbeeh_delete_done'));
  }

  Future<void> _add(SettingsService s) async {
    if (s.tasbeehCustom.length >= SettingsService.maxCustomTasbeeh) {
      showSnack(
        context,
        context.tr('tasbeeh_add_full', {
          'n': context.num(SettingsService.maxCustomTasbeeh),
        }),
      );
      return;
    }
    final res = await showDialog<(String, int)>(
      context: context,
      builder: (_) => const _AddTasbeehDialog(),
    );
    if (res == null) return;
    final key = await s.addCustomTasbeeh(res.$1, res.$2);
    if (key == null || !mounted) return;
    setState(() => _key = key);
    showSnack(context, context.tr('tasbeeh_add_done'));
  }

  Future<void> _more(SettingsService s) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _MoreSheet(selected: _key),
    );
    if (picked == null || !mounted) return;
    if (picked == _MoreSheet.addKey) {
      await _add(s);
    } else {
      setState(() => _key = picked);
    }
  }

  void _openBlind(SettingsService s) {
    final p = _phraseOf(s);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => TasbeehBlindScreen(phrase: p)));
  }

  Widget _chip(TasbeehPhrase p) {
    final on = p.key == _key;
    return ChoiceChip(
      key: Key('tchip_${p.key}'),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Text(
          p.text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: AppTheme.duaFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: on ? AppColors.white : AppColors.primary,
          ),
        ),
      ),
      selected: on,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      showCheckmark: false,
      side: BorderSide(color: AppColors.accent),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      onSelected: (_) => setState(() => _key = p.key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final phrase = _phraseOf(s);
    final all = allTasbeeh(s);
    final count = s.tasbeehCount(phrase.key);
    final total = all.fold<int>(0, (a, p) => a + s.tasbeehCount(p.key));
    final used = [
      for (final p in all)
        if (s.tasbeehCount(p.key) > 0) p,
    ];
    final size = MediaQuery.of(context).size;
    final circle = (size.width * 0.58).clamp(190.0, 300.0);
    final target = tasbeehTargetFor(s, phrase);
    final inRound = count % target;
    // التسبيحات الجاهزة فوك: أول خمسة، واللي مختارها إذا من «الأكثر»،
    // وتسبيحات المستخدم
    final quick = [
      ...kTasbeeh.take(kTasbeehQuick),
      if (!phrase.custom &&
          kTasbeeh.indexWhere((p) => p.key == phrase.key) >= kTasbeehQuick)
        phrase,
      for (final c in s.tasbeehCustom) TasbeehPhrase.fromCustom(c),
    ];
    final targets = [
      ...kTasbeehTargets,
      if (phrase.count != null && !kTasbeehTargets.contains(phrase.count))
        phrase.count!,
    ]..sort();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tasbeeh_title')),
        actions: [
          IconButton(
            tooltip: context.tr('tasbeeh_blind'),
            icon: const Icon(Icons.touch_app_outlined),
            onPressed: () => _openBlind(s),
          ),
          IconButton(
            tooltip: context.tr('tasbeeh_feel_title'),
            icon: const Icon(Icons.tune),
            onPressed: () => showTasbeehFeelSheet(context),
          ),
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
          // تسبيح بعد الصلاة: 33 ثم 33 ثم 33 ثم تمام المئة، كل وحدة بعدادها
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PrayerTasbeehScreen()),
            ),
            icon: const Icon(Icons.mosque_rounded),
            label: Text(context.tr('ptas_open')),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in quick) _chip(p),
              ActionChip(
                key: const Key('tasbeeh_more'),
                avatar: Icon(
                  Icons.format_list_bulleted_rounded,
                  color: AppColors.accent,
                ),
                label: Text(
                  context.tr('tasbeeh_more', {
                    'n': context.num(kTasbeeh.length),
                  }),
                ),
                onPressed: () => _more(s),
              ),
              ActionChip(
                key: const Key('tasbeeh_add'),
                avatar: Icon(Icons.add_rounded, color: AppColors.accent),
                label: Text(context.tr('tasbeeh_add')),
                onPressed: () => _add(s),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            phrase.text,
            key: const Key('tasbeeh_phrase'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: phrase.text.length > 40 ? 26 : 36,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          if (phrase.source != null) ...[
            const SizedBox(height: 6),
            Text(
              phrase.source!,
              key: const Key('tasbeeh_source'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ],
          const SizedBox(height: 16),
          if (s.tasbeehLook == 'classic' || s.tasbeehLook == 'jars')
            Center(
              child: Semantics(
                button: true,
                label: context.tr('tasbeeh_tap_label'),
                child: GestureDetector(
                  key: const ValueKey('tasbeeh_circle'),
                  onTap: () => _count(s),
                  child: SizedBox(
                    width: circle + 18,
                    height: circle + 18,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: inRound / target,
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
                            border: Border.all(
                              color: AppColors.accent,
                              width: 5,
                            ),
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
                                style: TextStyle(
                                  fontSize: 68,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accent,
                                ),
                              ),
                              Text(
                                context.tr('tasbeeh_of', {
                                  'n': context.num(inRound),
                                  't': context.num(target),
                                }),
                                style: TextStyle(
                                  fontSize: 17,
                                  color: AppColors.white,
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
            )
          else
            Center(
              child: TasbeehLookView(
                look: s.tasbeehLook,
                count: count,
                target: target,
                size: circle,
                color: Color(SettingsService.beadColors[s.beadColor]!),
                onTap: () => _count(s),
              ),
            ),
          _GoalCard(s: s),
          const SizedBox(height: 14),
          BeadString(key: _beads, onSwipe: () => _count(s)),
          Text(
            context.tr('tasbeeh_swipe_hint'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.textSoft),
          ),
          const SizedBox(height: 14),
          if (phrase.custom)
            // التسبيحة الخاصة: هدفها اللي كتبه المستخدم، ويكدر يحذفها
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  label: Text(
                    context.tr('tasbeeh_your_target', {
                      'n': context.num(target),
                    }),
                  ),
                ),
                TextButton.icon(
                  key: const Key('tasbeeh_delete'),
                  onPressed: () => _delete(s, phrase),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(context.tr('tasbeeh_delete')),
                ),
              ],
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final t in targets)
                  ChoiceChip(
                    label: Text(context.num(t)),
                    selected: target == t,
                    onSelected: (_) => s.setTasbeehFeel(target: t),
                  ),
              ],
            ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final p in used)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              p.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTheme.duaFont,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            context.num(s.tasbeehCount(p.key)),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (used.isNotEmpty) const Divider(),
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
                        style: TextStyle(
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

/// قائمة كل التسبيحات الواردة ويا مصادرها، وتسبيحات المستخدم
class _MoreSheet extends StatelessWidget {
  const _MoreSheet({required this.selected});
  final String selected;
  static const addKey = '__add__';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget tile(TasbeehPhrase p) {
      final on = p.key == selected;
      final sub = [
        if (p.custom)
          context.tr('tasbeeh_your_target', {'n': context.num(p.count ?? 0)})
        else if (p.source != null)
          p.source!,
      ];
      return ListTile(
        key: Key('tmore_${p.key}'),
        selected: on,
        title: Text(
          p.text,
          style: const TextStyle(
            fontFamily: AppTheme.duaFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: sub.isEmpty ? null : Text(sub.first),
        trailing: on
            ? Icon(Icons.check_circle_rounded, color: AppColors.accent)
            : null,
        onTap: () => Navigator.of(context).pop(p.key),
      );
    }

    Widget head(String key) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Text(
        context.tr(key),
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: .85,
        minChildSize: .4,
        maxChildSize: .95,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            head('tasbeeh_more_title'),
            for (final p in kTasbeeh) tile(p),
            const Divider(),
            head('tasbeeh_yours'),
            for (final c in s.tasbeehCustom) tile(TasbeehPhrase.fromCustom(c)),
            ListTile(
              key: const Key('tmore_add'),
              leading: Icon(Icons.add_circle_outline, color: AppColors.accent),
              title: Text(context.tr('tasbeeh_add')),
              onTap: () => Navigator.of(context).pop(addKey),
            ),
          ],
        ),
      ),
    );
  }
}

/// نافذة كتابة تسبيحة من عند المستخدم: النص والعدد
class _AddTasbeehDialog extends StatefulWidget {
  const _AddTasbeehDialog();
  @override
  State<_AddTasbeehDialog> createState() => _AddTasbeehDialogState();
}

class _AddTasbeehDialogState extends State<_AddTasbeehDialog> {
  final _text = TextEditingController();
  final _target = TextEditingController(text: '33');
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    _target.dispose();
    super.dispose();
  }

  void _save() {
    final text = _text.text.trim();
    final n = parseAnyDigits(_target.text);
    if (text.isEmpty) {
      setState(() => _error = context.tr('tasbeeh_add_empty'));
      return;
    }
    if (n == null || n <= 0) {
      setState(() => _error = context.tr('tasbeeh_add_bad_target'));
      return;
    }
    Navigator.of(context).pop((text, math.min(n, 100000)));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('tasbeeh_add_title')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('custom_text'),
              controller: _text,
              autofocus: true,
              maxLength: 160,
              minLines: 1,
              maxLines: 3,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.duaFont,
                fontSize: 22,
              ),
              decoration: InputDecoration(
                labelText: context.tr('tasbeeh_add_text'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('custom_target'),
              controller: _target,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]')),
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                labelText: context.tr('tasbeeh_add_target'),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final t in kTasbeehTargets)
                  ActionChip(
                    label: Text(context.num(t)),
                    onPressed: () => setState(() => _target.text = '$t'),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                key: const Key('custom_error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('tasbeeh_add_cancel')),
        ),
        FilledButton(
          key: const Key('custom_save'),
          onPressed: _save,
          child: Text(context.tr('tasbeeh_add_save')),
        ),
      ],
    );
  }
}

/// يزيد العدّ ويعطي الإحساس اللي اختاره المستخدم (نبضة أقوى عند الهدف).
void tasbeehCount(SettingsService s, String key, {int? target}) {
  final next = s.tasbeehCount(key) + 1;
  final t = (target ?? s.tasbeehTarget).clamp(1, 1 << 30);
  if (next % t == 0) {
    FeelService.pulse(s.tasbeehHaptic);
  } else {
    FeelService.tick(s.tasbeehHaptic);
  }
  if (s.beadSound != 'off') {
    FeelService.click(s.beadSound, s.soundsVolume);
  }
  s.setTasbeehCount(key, next);
}

/// إعدادات إحساس السبحة (تنطبق على الأذكار هم)
Future<void> showTasbeehFeelSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final s = AppScope.of(ctx);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ctx.tr('tasbeeh_feel_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                ctx.tr('tasbeeh_haptic'),
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final h in const ['off', 'light', 'medium'])
                    ChoiceChip(
                      label: Text(ctx.tr('tasbeeh_haptic_$h')),
                      selected: s.tasbeehHaptic == h,
                      onSelected: (_) {
                        s.setTasbeehFeel(haptic: h);
                        FeelService.tick(h);
                      },
                    ),
                ],
              ),
              Text(
                ctx.tr('tasbeeh_haptic_hint'),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
              const SizedBox(height: 8),
              const SizedBox(height: 10),
              Text(ctx.tr('bead_sound'), style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final k in SettingsService.beadSounds)
                    ChoiceChip(
                      key: Key('bead_sound_$k'),
                      label: Text(ctx.tr('bead_sound_$k')),
                      selected: s.beadSound == k,
                      onSelected: (_) {
                        s.setTasbeehStyle(sound: k);
                        if (k != 'off') FeelService.click(k, s.soundsVolume);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                ctx.tr('tasbeeh_look'),
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final k in SettingsService.tasbeehLooks)
                    ChoiceChip(
                      key: Key('tasbeeh_look_chip_$k'),
                      avatar: Icon(switch (k) {
                        'ring' => Icons.donut_large_rounded,
                        'disc' => Icons.pie_chart_rounded,
                        'amber' => Icons.more_vert_rounded,
                        'jars' => Icons.local_drink_rounded,
                        _ => Icons.circle_outlined,
                      }),
                      label: Text(ctx.tr('tasbeeh_look_$k')),
                      selected: s.tasbeehLook == k,
                      onSelected: (_) => s.setTasbeehStyle(look: k),
                    ),
                ],
              ),
              Text(
                ctx.tr('tasbeeh_look_hint'),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
              const SizedBox(height: 14),
              Text(ctx.tr('bead_color'), style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final e in SettingsService.beadColors.entries)
                    Tooltip(
                      message: ctx.tr('bead_color_${e.key}'),
                      child: InkWell(
                        key: Key('bead_color_${e.key}'),
                        customBorder: const CircleBorder(),
                        onTap: () => s.setTasbeehStyle(color: e.key),
                        child: CustomPaint(
                          size: const Size(40, 40),
                          painter: _BeadSwatch(
                            Color(e.value),
                            s.beadColor == e.key,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                ctx.tr('tasbeeh_goal'),
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final g in SettingsService.tasbeehGoals)
                    ChoiceChip(
                      key: Key('tasbeeh_goal_$g'),
                      label: Text(
                        g == 0 ? ctx.tr('tasbeeh_goal_off') : ctx.num(g),
                      ),
                      selected: s.tasbeehDailyGoal == g,
                      onSelected: (_) => s.setTasbeehStyle(goal: g),
                    ),
                ],
              ),
              const Divider(height: 28),
              SwitchListTile(
                key: const Key('tasbeeh_lock_switch'),
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.lock_clock_rounded),
                title: Text(ctx.tr('tasbeeh_lock')),
                subtitle: Text(ctx.tr('tasbeeh_lock_hint')),
                value: s.tasbeehLockOn,
                onChanged: (v) async {
                  if (v) await NotificationService.requestPermissions();
                  if (!ctx.mounted) return;
                  await syncTasbeehLock(ctx, s, on: v);
                },
              ),
              if (s.tasbeehLockOn)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: const Key('tasbeeh_lock_pick'),
                    icon: const Icon(Icons.checklist_rounded),
                    label: Text(
                      ctx.tr('tasbeeh_lock_pick', {
                        'n': ctx.num(s.tasbeehLockKeys.length),
                      }),
                    ),
                    onPressed: () => _pickLockDhikr(ctx, s),
                  ),
                ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ctx.tr('tasbeeh_volume')),
                subtitle: Text(ctx.tr('tasbeeh_volume_hint')),
                value: s.tasbeehVolumeKeys,
                onChanged: (v) => s.setTasbeehFeel(volumeKeys: v),
              ),
              const SizedBox(height: 6),
              Text(
                ctx.tr('tasbeeh_target_hint'),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// خيط حبّات مثل السبحة الحقيقية: ينزلق حبّة وحدة ويا كل عدّة،
/// والسحب عليه يعدّ هم.
class BeadString extends StatefulWidget {
  final VoidCallback onSwipe;
  const BeadString({super.key, required this.onSwipe});
  @override
  State<BeadString> createState() => _BeadStringState();
}

class _BeadStringState extends State<BeadString>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  int _passed = 0;
  double _drag = 0;

  void slide() {
    _passed++;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) {
        // السحب باتجاه القراءة (يمين لليسار بالعربي) يعدّ
        _drag += rtl ? -d.delta.dx : d.delta.dx;
        if (_drag > 34) {
          _drag = 0;
          widget.onSwipe();
        } else if (_drag < -34) {
          _drag = 0;
        }
      },
      onHorizontalDragEnd: (_) => _drag = 0,
      child: SizedBox(
        height: 86,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            painter: _BeadPainter(
              shift: Curves.easeOut.transform(_c.value),
              passed: _passed,
              rtl: rtl,
              bead: AppColors.primary,
              beadLight: AppColors.primaryMid,
              mark: AppColors.accent,
              thread: AppColors.textSoft,
            ),
          ),
        ),
      ),
    );
  }
}

class _BeadPainter extends CustomPainter {
  final double shift;
  final int passed;
  final bool rtl;
  final Color bead, beadLight, mark, thread;
  _BeadPainter({
    required this.shift,
    required this.passed,
    required this.rtl,
    required this.bead,
    required this.beadLight,
    required this.mark,
    required this.thread,
  });

  static const double r = 13;
  static const double gap = 33;

  Offset _at(Size size, double x) {
    // خيط متدلّي شوية مثل السبحة بين إيدين
    final w = size.width;
    final t = (x / w).clamp(0.0, 1.0);
    final sag = 22 * math.sin(t * math.pi);
    return Offset(x, 26 + sag);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = thread.withValues(alpha: .45)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(0, _at(size, 0).dy);
    for (double x = 0; x <= size.width; x += 6) {
      final p = _at(size, x);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, line);

    final dir = rtl ? -1.0 : 1.0;
    final n = (size.width / gap).ceil() + 2;
    final start = rtl ? size.width + gap : -gap;
    for (var i = 0; i < n; i++) {
      final x = start + dir * (i * gap + shift * gap);
      if (x < -r || x > size.width + r) continue;
      final c = _at(size, x);
      // كل ١١ حبّة وحدة مميّزة مثل الفاصلة بالسبحة
      final index = passed - i;
      final special = index % 11 == 0;
      final paint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.4),
          colors: special ? [Colors.white, mark] : [beadLight, bead],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(
        c.translate(0, 2),
        r,
        Paint()..color = const Color(0x22000000),
      );
      canvas.drawCircle(c, special ? r + 1.5 : r, paint);
    }
  }

  @override
  bool shouldRepaint(_BeadPainter o) =>
      o.shift != shift || o.passed != passed || o.bead != bead;
}

/// وضع العدّ بدون نظر: الضغط بأي مكان يعدّ، وأزرار الصوت إذا مفعّلة.
/// الشاشة تبقى شاغلة حتى ما تنطفي أثناء التسبيح.
class TasbeehBlindScreen extends StatefulWidget {
  final TasbeehPhrase phrase;
  const TasbeehBlindScreen({super.key, required this.phrase});
  @override
  State<TasbeehBlindScreen> createState() => _TasbeehBlindScreenState();
}

class _TasbeehBlindScreenState extends State<TasbeehBlindScreen> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(SettingsService s, KeyEvent e) {
    if (!s.tasbeehVolumeKeys) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k != LogicalKeyboardKey.audioVolumeUp &&
        k != LogicalKeyboardKey.audioVolumeDown) {
      return KeyEventResult.ignored;
    }
    // نعدّ عند الضغط بس، ونمنع تغيير الصوت
    if (e is KeyDownEvent) {
      tasbeehCount(
        s,
        widget.phrase.key,
        target: tasbeehTargetFor(s, widget.phrase),
      );
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final count = s.tasbeehCount(widget.phrase.key);
    final target = tasbeehTargetFor(s, widget.phrase);
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (_, e) => _onKey(s, e),
      child: Scaffold(
        backgroundColor: Color.lerp(AppColors.primary, Colors.black, .55),
        body: Semantics(
          button: true,
          label: context.tr('tasbeeh_tap_label'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => tasbeehCount(s, widget.phrase.key, target: target),
            child: SafeArea(
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.phrase.text,
                          style: TextStyle(
                            fontFamily: AppTheme.duaFont,
                            fontSize: 30,
                            color: AppColors.accentSoft,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.num(count),
                          style: TextStyle(
                            fontSize: 96,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent,
                          ),
                        ),
                        Text(
                          context.tr('tasbeeh_of', {
                            'n': context.num(count % target),
                            't': context.num(target),
                          }),
                          style: const TextStyle(
                            fontSize: 20,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: Text(
                            s.tasbeehVolumeKeys
                                ? '${context.tr('tasbeeh_blind_hint')}\n${context.tr('tasbeeh_volume_on')}'
                                : context.tr('tasbeeh_blind_hint'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white60,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    child: IconButton(
                      tooltip: context.tr('tasbeeh_blind_exit'),
                      iconSize: 30,
                      color: Colors.white70,
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// خرزة صغيرة للون المختار (بلمعة)، وعليها حلقة إذا مختارة
class _BeadSwatch extends CustomPainter {
  _BeadSwatch(this.color, this.on);
  final Color color;
  final bool on;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    BeadPaint(color).bead(canvas, c, size.width * .34);
    if (on) {
      canvas.drawCircle(
        c,
        size.width * .48,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = AppColors.accent,
      );
    }
  }

  @override
  bool shouldRepaint(_BeadSwatch o) => o.color != color || o.on != on;
}

/// هدف اليوم بالمسبحة (اختياري)، وسجل آخر ٧ أيام
class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.s});
  final SettingsService s;

  @override
  Widget build(BuildContext context) {
    final goal = s.tasbeehDailyGoal;
    final now = DateTime.now();
    final today = s.tasbeehOn(now);
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
    final vals = [for (final d in days) s.tasbeehOn(d)];
    final top = [
      goal,
      ...vals,
    ].reduce((a, b) => a > b ? a : b).clamp(1, 1 << 30);
    if (goal == 0 && vals.every((v) => v == 0)) return const SizedBox.shrink();
    final names = MaterialLocalizations.of(context).narrowWeekdays;
    return Card(
      key: const Key('tasbeeh_goal_card'),
      margin: const EdgeInsets.only(top: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              goal == 0
                  ? context.tr('tasbeeh_today_n', {'n': context.num(today)})
                  : context.tr('tasbeeh_goal_of', {
                      'n': context.num(today),
                      'g': context.num(goal),
                      'p': context.num(
                        (today * 100 / goal).clamp(0, 100).round(),
                      ),
                    }),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (goal > 0) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (today / goal).clamp(0, 1),
                  minHeight: 9,
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 84,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: (vals[i] / top).clamp(.04, 1),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == 6
                                        ? AppColors.accent
                                        : AppColors.primary.withValues(
                                            alpha: .45,
                                          ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            names[days[i].weekday % 7],
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSoft,
                            ),
                          ),
                        ],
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

/// يجهّز إشعار المسبحة بقفل الشاشة: النصوص والأهداف وأسماء الأزرار باللغة الحالية
Future<void> syncTasbeehLock(
  BuildContext context,
  SettingsService s, {
  bool? on,
  List<String>? keys,
}) {
  final all = {for (final p in allTasbeeh(s)) p.key: p};
  final chosen = [
    for (final k in keys ?? s.tasbeehLockKeys)
      if (all[k] != null) all[k]!,
  ];
  final cfg = jsonEncode({
    'list': [
      for (final p in chosen)
        {'k': p.key, 't': p.text, 'n': tasbeehTargetFor(s, p)},
    ],
    'labels': {
      'plus': context.tr('tasbeeh_lock_plus'),
      'next': context.tr('tasbeeh_lock_next'),
      'close': context.tr('tasbeeh_lock_close'),
      'rounds': context.tr('tasbeeh_lock_rounds'),
      'channel': context.tr('tasbeeh_lock'),
    },
    'arabicDigits': context.num(1) != '1',
    'haptic': s.tasbeehHaptic,
    'sound': s.beadSound,
    'vol': s.soundsVolume,
  });
  return s.setTasbeehLock(on: on, keys: keys, cfg: cfg);
}

/// اختيار الأذكار اللي يدور بيها زر «التالي» بإشعار القفل
Future<void> _pickLockDhikr(BuildContext context, SettingsService s) async {
  final picked = [...s.tasbeehLockKeys];
  final res = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ctx.tr('tasbeeh_lock_pick_title'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final p in allTasbeeh(s))
                    CheckboxListTile(
                      key: Key('lock_pick_${p.key}'),
                      value: picked.contains(p.key),
                      title: Text(
                        p.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontFamily: AppTheme.duaFont),
                      ),
                      onChanged: (v) => set(() {
                        if (v == true) {
                          picked.add(p.key);
                        } else if (picked.length > 1) {
                          picked.remove(p.key);
                        }
                      }),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton(
                key: const Key('lock_pick_save'),
                onPressed: () => Navigator.pop(ctx, picked),
                child: Text(ctx.tr('save')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (res == null || !context.mounted) return;
  await syncTasbeehLock(context, s, keys: res);
}
