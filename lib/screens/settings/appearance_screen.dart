import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/app_icon_service.dart';
import '../../services/settings_service.dart';
import '../../services/user_background.dart';
import '../../theme/app_theme.dart';
import '../../theme/scenes.dart';
import '../../widgets/jood_art.dart';
import '../../widgets/common.dart';
import '../../widgets/rainbow_picker.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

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
          const SizedBox(height: 6),
          TextButton.icon(
            key: const Key('color_reset'),
            onPressed:
                s.colorTheme == kDefaultPaletteId && s.colorShade == 'mid'
                ? null
                : () async {
                    await s.resetColors();
                    if (context.mounted) {
                      showSnack(context, context.tr('color_reset_done'));
                    }
                  },
            icon: const Icon(Icons.restart_alt),
            label: Text(context.tr('color_reset')),
          ),
          const SizedBox(height: 6),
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
        _CustomColorTile(s: s),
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

/// "لونك الخاص": دائرة قوس قزح تفتح شريط كل الألوان.
class _CustomColorTile extends StatelessWidget {
  const _CustomColorTile({required this.s});
  final SettingsService s;

  @override
  Widget build(BuildContext context) {
    final on = s.colorTheme == kCustomPaletteId;
    final mine = s.customColor == 0 ? null : Color(s.customColor);
    return Semantics(
      button: true,
      selected: on,
      label: context.tr('custom_color'),
      child: InkWell(
        key: const Key('custom_color_tile'),
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final picked = await showRainbowPicker(
            context,
            initial: mine ?? AppColors.primary,
            title: context.tr('custom_color_title'),
          );
          if (picked != null) await s.setCustomColor(picked.toARGB32());
        },
        child: SizedBox(
          width: 92,
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const SweepGradient(
                    colors: [
                      Color(0xFFE53935),
                      Color(0xFFFDD835),
                      Color(0xFF43A047),
                      Color(0xFF00ACC1),
                      Color(0xFF1E88E5),
                      Color(0xFF8E24AA),
                      Color(0xFFE53935),
                    ],
                  ),
                  border: Border.all(
                    color: on ? AppColors.text : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: mine ?? Colors.white,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: on
                        ? Icon(
                            Icons.check,
                            size: 16,
                            color: readableOn(mine ?? Colors.white),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('custom_color'),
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
          for (final st in const ['flat', '3d', 'soft', 'glass'])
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
        color: style == 'glass' ? null : AppColors.cream,
        gradient: style == 'glass'
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primarySoft, AppColors.accentSoft],
              )
            : null,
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
          _MyPhotoTile(s: s),
          for (final sc in kScenes)
            tile(sc.id, context.isAr ? sc.nameAr : sc.nameEn, SceneView(sc)),
        ],
      ),
    );
  }
}

/// شكل ركن الأطفال: كما هو (الأساس)، رسوم دافئة، رسوم ليلية.
/// كل خيار بصورته حتى يشوف الشكل قبل ما يختار.
class KidsLookChooser extends StatelessWidget {
  const KidsLookChooser({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget tile(String id, Widget preview) {
      final selected = s.kidsLook == id;
      final name = context.tr('kids_look_$id');
      return Semantics(
        button: true,
        selected: selected,
        label: name,
        child: InkWell(
          key: ValueKey('kids_look_$id'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => s.setKidsLook(id),
          child: SizedBox(
            width: 100,
            child: Column(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.accentSoft,
                      width: selected ? 3 : 1,
                    ),
                  ),
                  child: preview,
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

    const c = Color(0xFFF5B041);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
      child: Wrap(
        spacing: 8,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          tile(
            'icons',
            Center(
              child: Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.front_hand_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),
          tile('day', const KidArt(id: 'duas', color: c, size: 78)),
          tile(
            'night',
            const KidArt(id: 'duas', color: c, night: true, size: 78),
          ),
        ],
      ),
    );
  }
}

/// "اختر خلفية من صورك": صورة من موبايل المستخدم، تبقى على موبايله بس.
class _MyPhotoTile extends StatelessWidget {
  const _MyPhotoTile({required this.s});
  final SettingsService s;

  @override
  Widget build(BuildContext context) {
    final file = UserBackground.file(s);
    final selected = s.homeScene == UserBackground.sceneId && file != null;
    Future<void> pick() async {
      final ok = await UserBackground.pick(s);
      if (ok && context.mounted) {
        showSnack(context, context.tr('my_photo_done'));
      }
    }

    return Semantics(
      button: true,
      selected: selected,
      label: context.tr('my_photo'),
      child: SizedBox(
        width: 96,
        child: Column(
          children: [
            InkWell(
              key: const Key('my_photo_tile'),
              borderRadius: BorderRadius.circular(14),
              onTap: file == null || selected
                  ? pick
                  : () => s.setHomeScene(UserBackground.sceneId),
              child: Container(
                width: 84,
                height: 116,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.accentSoft,
                    width: selected ? 3 : 1,
                  ),
                ),
                child: file == null
                    ? Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 34,
                        color: AppColors.primary,
                      )
                    : Image.file(
                        file,
                        key: ValueKey(file.path),
                        fit: BoxFit.cover,
                        cacheWidth: 240,
                        errorBuilder: (_, _, _) =>
                            Icon(Icons.broken_image, color: AppColors.primary),
                      ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr(file == null ? 'my_photo' : 'my_photo_change'),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(fontSize: 14),
            ),
            if (file != null)
              InkWell(
                key: const Key('my_photo_remove'),
                onTap: () => UserBackground.remove(s),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Text(
                    context.tr('my_photo_remove'),
                    style: TextStyle(fontSize: 13, color: AppColors.danger),
                  ),
                ),
              ),
          ],
        ),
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
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('icon_title'))),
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
