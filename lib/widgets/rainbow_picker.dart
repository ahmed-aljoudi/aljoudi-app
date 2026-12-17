import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme/app_theme.dart';

/// يفتح لوحة اختيار لون حر: شريط فيه كل الألوان (قوس قزح)، وشريط للفاتح
/// والغامق (يوصل للأبيض والأسود)، وشريط لقوة اللون (يوصل للرمادي).
/// يرجّع اللون اللي اختاره، أو null إذا لغى.
Future<Color?> showRainbowPicker(
  BuildContext context, {
  required Color initial,
  required String title,
}) {
  return showModalBottomSheet<Color>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _RainbowSheet(initial: initial, title: title),
  );
}

class _RainbowSheet extends StatefulWidget {
  const _RainbowSheet({required this.initial, required this.title});
  final Color initial;
  final String title;

  @override
  State<_RainbowSheet> createState() => _RainbowSheetState();
}

class _RainbowSheetState extends State<_RainbowSheet> {
  late HSLColor _c;

  @override
  void initState() {
    super.initState();
    _c = HSLColor.fromColor(widget.initial.withValues(alpha: 1));
  }

  Color get _color => _c.toColor();

  @override
  Widget build(BuildContext context) {
    final fg = readableOn(_color);
    final hueStops = [
      for (var h = 0; h <= 360; h += 30)
        HSLColor.fromAHSL(1, h % 360.0, 1, .5).toColor(),
    ];
    final mid = HSLColor.fromAHSL(1, _c.hue, _c.saturation, .5).toColor();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            // المعاينة: الكتابة تتبدّل غامقة أو فاتحة وحدها حتى تبين
            Container(
              key: const Key('rainbow_preview'),
              height: 78,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.accentSoft),
              ),
              child: Text(
                context.tr('color_preview'),
                style: TextStyle(
                  color: fg,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _label(context, 'color_hue'),
            GradientBar(
              key: const Key('hue_bar'),
              colors: hueStops,
              value: _c.hue / 360,
              onChanged: (v) => setState(() {
                _c = _c.withHue((v * 360).clamp(0, 359.9));
                // إذا كان أبيض أو أسود أو رمادي، رجّعه لون حتى يبين الاختيار
                if (_c.saturation < .15) _c = _c.withSaturation(.75);
                if (_c.lightness < .12 || _c.lightness > .9) {
                  _c = _c.withLightness(.5);
                }
              }),
            ),
            const SizedBox(height: 12),
            _label(context, 'color_light'),
            GradientBar(
              key: const Key('light_bar'),
              colors: [Colors.black, mid, Colors.white],
              value: _c.lightness,
              onChanged: (v) => setState(() => _c = _c.withLightness(v)),
            ),
            const SizedBox(height: 12),
            _label(context, 'color_sat'),
            GradientBar(
              key: const Key('sat_bar'),
              colors: [
                HSLColor.fromAHSL(1, _c.hue, 0, _c.lightness).toColor(),
                HSLColor.fromAHSL(1, _c.hue, 1, _c.lightness).toColor(),
              ],
              value: _c.saturation,
              onChanged: (v) => setState(() => _c = _c.withSaturation(v)),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.tr('cancel')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('rainbow_done'),
                    onPressed: () => Navigator.pop(context, _color),
                    child: Text(context.tr('color_choose')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String key) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      context.tr(key),
      style: TextStyle(fontSize: 15, color: AppColors.textSoft),
    ),
  );
}

/// شريط ملوّن تسحب عليه أو تدكّ بأي مكان حتى تختار. القيمة من 0 لـ 1.
/// الشريط دائماً من اليسار لليمين (مثل قوس قزح) حتى بالعربي.
class GradientBar extends StatelessWidget {
  const GradientBar({
    super.key,
    required this.colors,
    required this.value,
    required this.onChanged,
  });
  final List<Color> colors;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          void at(double dx) => onChanged((dx / w).clamp(0.0, 1.0));
          final x = value.clamp(0.0, 1.0) * w;
          return Semantics(
            slider: true,
            value: '${(value * 100).round()}%',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => at(d.localPosition.dx),
              onHorizontalDragStart: (d) => at(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => at(d.localPosition.dx),
              child: SizedBox(
                height: 40,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 30,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        gradient: LinearGradient(colors: colors),
                        border: Border.all(color: Colors.black12),
                      ),
                    ),
                    Positioned(
                      left: (x - 14).clamp(-4.0, w - 24),
                      child: Container(
                        width: 28,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black38, blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
