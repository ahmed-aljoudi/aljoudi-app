import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/common.dart';

/// قارئ المصحف: صفحة صفحة (٦٠٤ صفحة)، ويحفظ آخر صفحة تلقائياً
class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({super.key, required this.initialPage});
  final int initialPage;
  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late final PageController _controller;
  late int _page;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage.clamp(1, QuranService.totalPages);
    _controller = PageController(initialPage: _page - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppScope.read(context).setLastQuranPage(_page);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _page = index + 1);
    AppScope.read(context).setLastQuranPage(_page);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final first = QuranService.page(_page).first;
    final surahName = QuranService.surah(first.surah).name;
    return Scaffold(
      backgroundColor: const Color(0xFFFFFDF6),
      appBar: AppBar(
        title: Text('سورة $surahName'),
        actions: [
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease),
            onPressed: () => s.setQuranFontSize(s.quranFontSize - 2),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase),
            onPressed: () => s.setQuranFontSize(s.quranFontSize + 2),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: QuranService.totalPages,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, index) =>
            _MushafPage(page: index + 1, fontSize: s.quranFontSize),
      ),
      bottomNavigationBar: Container(
        color: AppColors.green,
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          10 + MediaQuery.of(context).padding.bottom,
        ),
        child: Row(
          children: [
            const Icon(Icons.bookmark, color: AppColors.gold),
            const SizedBox(width: 6),
            Text(
              'الصفحة ${Arabic.digits(_page)}',
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              'الجزء ${Arabic.digits(QuranService.juzOfPage(_page))}',
              style: const TextStyle(color: AppColors.goldLight, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _MushafPage extends StatefulWidget {
  const _MushafPage({required this.page, required this.fontSize});
  final int page;
  final double fontSize;
  @override
  State<_MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<_MushafPage> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _verseActions(int surahNo, int ayah) {
    final text = QuranService.verse(surahNo, ayah, stripBasmala: true);
    final reference = QuranService.reference(surahNo, ayah, ayah);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.white,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                reference,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.green,
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.35,
                ),
                child: SingleChildScrollView(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.quranFont,
                      fontSize: 24,
                      height: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Builder(
                builder: (btnCtx) => FilledButton.icon(
                  onPressed: () async {
                    await ShareService.shareText(
                      btnCtx,
                      '﴿$text﴾',
                      reference: reference,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.share),
                  label: const Text('مشاركة الآية'),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: '﴿$text﴾\n[$reference]'),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) showSnack(context, 'تم نسخ الآية');
                },
                icon: const Icon(Icons.copy),
                label: const Text('نسخ الآية'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final segments = QuranService.page(widget.page);
    final children = <Widget>[];
    for (final seg in segments) {
      if (seg.start == 1) {
        children.add(_SurahBanner(name: QuranService.surah(seg.surah).name));
        if (seg.surah != 1 && seg.surah != 9) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                QuranService.basmala,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.quranFont,
                  fontSize: widget.fontSize,
                  color: AppColors.green,
                ),
              ),
            ),
          );
        }
      }
      final spans = <InlineSpan>[];
      for (var a = seg.start; a <= seg.end; a++) {
        final r = TapGestureRecognizer()
          ..onTap = () => _verseActions(seg.surah, a);
        _recognizers.add(r);
        spans.add(
          TextSpan(
            text: QuranService.verse(seg.surah, a, stripBasmala: true),
            recognizer: r,
          ),
        );
        spans.add(
          TextSpan(
            text: ' ﴿${Arabic.digits(a)}﴾ ',
            style: const TextStyle(
              color: AppColors.gold,
              fontWeight: FontWeight.w700,
            ),
            recognizer: r,
          ),
        );
      }
      children.add(
        Text.rich(
          TextSpan(children: spans),
          textAlign: TextAlign.justify,
          style: TextStyle(
            fontFamily: AppTheme.quranFont,
            fontSize: widget.fontSize,
            height: 2.1,
            color: AppColors.text,
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...children,
            const SizedBox(height: 10),
            Text(
              'اضغط على أي آية حتى تشاركها أو تنسخها',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSoft.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahBanner extends StatelessWidget {
  const _SurahBanner({required this.name});
  final String name;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.green,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold, width: 2),
      ),
      child: Text(
        'سُورَةُ $name',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: AppTheme.duaFont,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: AppColors.gold,
        ),
      ),
    );
  }
}
