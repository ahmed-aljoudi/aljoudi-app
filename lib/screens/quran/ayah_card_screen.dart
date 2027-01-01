import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../config/app_config.dart';
import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// تصميم للبطاقة: خلفية ولون كتابة
class _CardStyle {
  final Gradient background;
  final Color text;
  final Color accent;
  const _CardStyle(this.background, this.text, this.accent);
}

// ألوان البطاقة ثابتة (ما تتغير ويا الوضع الليلي) حتى الصورة تطلع نفسها
const _styles = [
  _CardStyle(
    LinearGradient(
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
      colors: [Color(0xFFD9692B), Color(0xFFF2A93B), Color(0xFFEE9FB2)],
    ),
    Colors.white,
    Color(0xFFFFF3D6),
  ),
  _CardStyle(
    LinearGradient(colors: [Color(0xFFFFF8F1), Color(0xFFFCE6EC)]),
    Color(0xFF3A2418),
    Color(0xFFB4501A),
  ),
  _CardStyle(
    LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF2B1D14), Color(0xFF4A2E1C)],
    ),
    Color(0xFFF7E7C6),
    Color(0xFFF2B33D),
  ),
  _CardStyle(
    LinearGradient(colors: [Color(0xFFFDE8D7), Color(0xFFFCEBC4)]),
    Color(0xFF5A3A22),
    Color(0xFFB4501A),
  ),
];

/// يحوّل الآية لصورة حلوة تنشارك بالحالات، ويا اسم التطبيق صغير تحت
class AyahCardScreen extends StatefulWidget {
  const AyahCardScreen({
    super.key,
    required this.text,
    required this.reference,
    this.quran = true,
    this.hadith = false,
  });
  final String text;
  final String reference;

  /// false: دعاء أو ذكر أو حديث (أحمد ٣١ ك١: «شارك كصورة» ويا المصدر دائمًا)
  final bool quran;

  /// حديث: النص بين «»
  final bool hadith;
  @override
  State<AyahCardScreen> createState() => _AyahCardScreenState();
}

class _AyahCardScreenState extends State<AyahCardScreen> {
  final _key = GlobalKey();
  int _style = 0;
  bool _busy = false;

  Future<void> _share(BuildContext btnCtx) async {
    setState(() => _busy = true);
    final origin = btnCtx.findRenderObject() as RenderBox?;
    try {
      final box =
          _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/aljoodi_ayah.png');
      await file.writeAsBytes(data!.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: widget.quran
              ? '﴿${widget.text}﴾ [${widget.reference}]'
              : '${widget.hadith ? '«${widget.text}»' : widget.text}\n(${widget.reference})',
          sharePositionOrigin: origin == null || !origin.hasSize
              ? null
              : origin.localToGlobal(Offset.zero) & origin.size,
        ),
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('share_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = _styles[_style];
    final long = widget.text.length > 260;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr(widget.quran ? 'ayah_card' : 'share_as_image')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          RepaintBoundary(
            key: _key,
            child: AspectRatio(
              aspectRatio: 4 / 5,
              child: Container(
                decoration: BoxDecoration(
                  gradient: st.background,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 14),
                child: Column(
                  children: [
                    Icon(Icons.auto_awesome, color: st.accent, size: 26),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 320),
                            child: Text(
                              widget.quran
                                  ? AppTheme.qt('﴿${widget.text}﴾')
                                  : widget.hadith
                                  ? '«${widget.text}»'
                                  : widget.text,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: widget.quran
                                    ? AppTheme.quranFont
                                    : AppTheme.duaFont,
                                fontFamilyFallback: widget.quran
                                    ? AppTheme.quranFallback
                                    : null,
                                fontSize: long ? 20 : 26,
                                height: 2,
                                color: st.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      widget.reference,
                      key: const ValueKey('card_reference'),
                      textAlign: TextAlign.center,
                      textDirection: widget.quran ? null : TextDirection.rtl,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: st.accent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppConfig.appNameAr,
                      style: TextStyle(
                        fontSize: 11,
                        color: st.text.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(context.tr('ayah_card_style'), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            children: [
              for (var i = 0; i < _styles.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _style = i),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: _styles[i].background,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: i == _style ? AppColors.primary : Colors.black26,
                        width: i == _style ? 3 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Builder(
            builder: (btnCtx) => FilledButton.icon(
              onPressed: _busy ? null : () => _share(btnCtx),
              icon: const Icon(Icons.share),
              label: Text(context.tr('ayah_card_share')),
            ),
          ),
        ],
      ),
    );
  }
}
