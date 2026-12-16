import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/app_icon_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/scenes.dart';
import '../../widgets/common.dart';

/// اختيار مجموعة ألوان التطبيق: دوائر ملوّنة، الضغط عليها يغيّر الألوان فوراً
class PaletteChooser extends StatelessWidget {
  const PaletteChooser({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          _paletteWrap(context, s),
          const SizedBox(height: 12),
          Text(
            context.tr('color_shade_title'),
            style: TextStyle(fontSize: 15, color: AppColors.textSoft),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final sh in const ['light', 'mid', 'deep'])
                ChoiceChip(
                  label: Text(context.tr('color_shade_$sh')),
                  selected: s.colorShade == sh,
                  onSelected: (_) => s.setColorShade(sh),
                ),
            ],
          ),
          if (paletteById(s.colorTheme).nightBg != null && !AppColors.dark)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                context.tr('palette_night_hint'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ),
        ],
      ),
    );
  }

  Widget _paletteWrap(BuildContext context, SettingsService s) {
    return Wrap(
      spacing: 10,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        for (final p in kPalettes)
          Semantics(
            button: true,
            selected: p.id == s.colorTheme,
            label: context.isAr ? p.nameAr : p.nameEn,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => s.setColorTheme(p.id),
              child: SizedBox(
                width: 92,
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: p.gradient,
                        ),
                        border: Border.all(
                          color: p.id == s.colorTheme
                              ? AppColors.text
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: p.id == s.colorTheme
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (context.isAr ? p.nameAr : p.nameEn).split(' (').first,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// شكل الواجهة: مسطّح أو مجسّم أو ناعم بارز. كل خيار بمعاينة صغيرة.
class UiStyleChooser extends StatelessWidget {
  const UiStyleChooser({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
      child: Row(
        children: [
          for (final st in const ['flat', '3d', 'soft'])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Semantics(
                  button: true,
                  selected: s.uiStyle == st,
                  label: context.tr('ui_style_$st'),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => s.setUiStyle(st),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: s.uiStyle == st
                              ? AppColors.primary
                              : AppColors.accentSoft,
                          width: s.uiStyle == st ? 2.5 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          _StylePreview(st),
                          const SizedBox(height: 6),
                          Text(
                            context.tr('ui_style_$st'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// معاينة صغيرة لكل شكل (بدون ما نغيّر الشكل الحالي)
class _StylePreview extends StatelessWidget {
  final String style;
  const _StylePreview(this.style);
  @override
  Widget build(BuildContext context) {
    final old = AppDeco.style;
    AppDeco.style = style;
    final box = AppDeco.surface(radius: 10);
    final colored = AppDeco.colored(radius: 10);
    final badge = AppDeco.iconBadge();
    AppDeco.style = old;
    return Container(
      height: 74,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Expanded(child: Container(decoration: colored)),
          const SizedBox(height: 7),
          Expanded(
            child: Container(
              decoration: box,
              alignment: Alignment.center,
              child: Container(width: 16, height: 16, decoration: badge),
            ),
          ),
        ],
      ),
    );
  }
}

/// خلفية بطاقة الصلاة بالرئيسية: مشاهد جوامع مرسومة (بدون أو وحدة منها)
class SceneChooser extends StatelessWidget {
  const SceneChooser({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget tile(String id, String name, Widget child) {
      final selected = s.homeScene == id;
      return Semantics(
        button: true,
        selected: selected,
        label: name,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => s.setHomeScene(id),
          child: SizedBox(
            width: 96,
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 116,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.accentSoft,
                      width: selected ? 3 : 1,
                    ),
                  ),
                  child: child,
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
      child: Wrap(
        spacing: 6,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          tile(
            'none',
            context.tr('scene_none'),
            Container(
              color: AppColors.primarySoft,
              child: Icon(Icons.block, color: AppColors.primary),
            ),
          ),
          for (final sc in kScenes)
            tile(sc.id, context.isAr ? sc.nameAr : sc.nameEn, SceneView(sc)),
        ],
      ),
    );
  }
}

/// اختيار أيقونة التطبيق (أندرويد)
class AppIconScreen extends StatefulWidget {
  const AppIconScreen({super.key});
  @override
  State<AppIconScreen> createState() => _AppIconScreenState();
}

class _AppIconScreenState extends State<AppIconScreen> {
  String? _current;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    AppIconService.current().then((v) {
      if (mounted) setState(() => _current = v);
    });
  }

  Future<void> _pick(String id) async {
    if (_busy || id == _current) return;
    setState(() => _busy = true);
    final ok = await AppIconService.set(id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _current = id;
    });
    showSnack(context, context.tr(ok ? 'icon_changed' : 'icon_failed'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('icon_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Text(
              context.tr(
                AppIconService.supported ? 'icon_intro' : 'icon_android_only',
              ),
              style: TextStyle(fontSize: 16, color: AppColors.textSoft),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 12,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: [
                for (final o in AppIconService.options)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: AppIconService.supported ? () => _pick(o.id) : null,
                    child: SizedBox(
                      width: 104,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: o.id == _current
                                    ? AppColors.primary
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                o.preview,
                                width: 88,
                                height: 88,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.tr(o.nameKey),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
