import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/printed_mushaf.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// اختيار خط المصحف: كل خط يظهر بنفسه حتى تشوف شكله قبل ما تختار.
class QuranFontPicker extends StatelessWidget {
  const QuranFontPicker({super.key});

  static const _sample = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

  /// نفس البسملة بالرسم العثماني (مثل مصحف المدينة المطبوع)
  static const _sampleUthmani = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('qfont_title'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        // المصحف المطبوع: صفحات المجمع نفسها (اختيار واحد ويا الخطوط).
        // تنزل من داخل التطبيق بس لمن يختارها (بدون Google Play Asset Delivery
        // اللي جانت سبب تسكير 1.10 عند الفتح).
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: PrintedMushafOption(),
        ),
        for (final (id, family, key) in AppTheme.quranFonts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _FontOption(
              label: context.tr(key),
              family: family,
              sample: id == AppTheme.madinahFontId ? _sampleUthmani : _sample,
              selected: !s.printedMushaf && s.quranFontId == id,
              // خطّي أميري يرسمون الحركات بمستوى ثابت بعيد عن الحرف
              note: id == 'amiri_quran' || id == 'amiri'
                  ? context.tr('qfont_marks_far')
                  : null,
              onTap: () {
                if (s.printedMushaf) s.setPrintedMushaf(false);
                s.setQuranFontId(id);
              },
            ),
          ),
      ],
    );
  }
}

class _FontOption extends StatelessWidget {
  const _FontOption({
    required this.label,
    required this.family,
    required this.sample,
    required this.selected,
    required this.onTap,
    this.note,
  });

  final String? note;

  final String label;
  final String family;
  final String sample;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.10)
          : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.primarySoft,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primary : AppColors.textSoft,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sample,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: family,
                        fontSize: 24,
                        height: 2.1,
                      ),
                    ),
                    Text(
                      label,
                      style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                    ),
                    if (note != null)
                      Text(
                        note!,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSoft,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// خيار المصحف المطبوع: ينزّل صفحات مجمع الملك فهد مرة وحدة، وبعدها
/// المصحف ينعرض صفحات مثل الورق. ينختار مثل أي خط، ويرجع للخط بضغطة.
class PrintedMushafOption extends StatefulWidget {
  const PrintedMushafOption({super.key});

  @override
  State<PrintedMushafOption> createState() => _PrintedMushafOptionState();
}

class _PrintedMushafOptionState extends State<PrintedMushafOption> {
  @override
  void initState() {
    super.initState();
    if (!PrintedMushaf.ready) PrintedMushaf.refresh();
  }

  String _size(BuildContext context) {
    final mb = PrintedMushaf.totalBytes > 0
        ? (PrintedMushaf.totalBytes / 1048576).round()
        : 52;
    return context.tr('printed_size', {'n': context.num(mb)});
  }

  Future<void> _remove() async {
    final s = AppScope.read(context);
    final ok = await confirmDanger(
      context,
      titleKey: 'printed_remove',
      messageKey: 'printed_remove_msg',
    );
    if (!ok) return;
    await s.setPrintedMushaf(false);
    await PrintedMushaf.remove();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ValueListenableBuilder<PrintedState>(
      valueListenable: PrintedMushaf.state,
      builder: (context, st, _) {
        final ready = st == PrintedState.ready;
        final selected = ready && s.printedMushaf;
        Widget action;
        switch (st) {
          case PrintedState.ready:
            action = TextButton.icon(
              key: const ValueKey('printed_remove'),
              onPressed: _remove,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text(context.tr('printed_remove')),
            );
          case PrintedState.downloading:
            action = ValueListenableBuilder<double>(
              valueListenable: PrintedMushaf.progress,
              builder: (context, p, _) => Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(value: p > 0 ? p : null),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.tr('printed_downloading', {
                      'p': context.num((p * 100).round()),
                    }),
                    style: const TextStyle(fontSize: 13),
                  ),
                  TextButton(
                    onPressed: PrintedMushaf.cancel,
                    child: Text(context.tr('printed_cancel')),
                  ),
                ],
              ),
            );
          case PrintedState.unavailable:
            action = Text(
              context.tr('printed_unavailable'),
              style: TextStyle(fontSize: 13, color: AppColors.textSoft),
            );
          default:
            action = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (st == PrintedState.failed)
                  Text(
                    context.tr('printed_failed'),
                    style: const TextStyle(fontSize: 13, color: Colors.red),
                  ),
                FilledButton.icon(
                  key: const ValueKey('printed_download'),
                  onPressed: PrintedMushaf.download,
                  icon: const Icon(Icons.download, size: 18),
                  label: Text(
                    '${context.tr('printed_download')} (${_size(context)})',
                  ),
                ),
              ],
            );
        }
        return Material(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.10)
              : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.primarySoft,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            key: const ValueKey('printed_option'),
            borderRadius: BorderRadius.circular(14),
            onTap: ready ? () => s.setPrintedMushaf(true) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected
                          ? AppColors.primary
                          : (ready
                                ? AppColors.textSoft
                                : AppColors.primarySoft),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('printed_title'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('printed_hint'),
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSoft,
                          ),
                        ),
                        const SizedBox(height: 6),
                        action,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
