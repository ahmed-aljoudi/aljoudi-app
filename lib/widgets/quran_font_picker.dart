import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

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
        for (final (id, family, key) in AppTheme.quranFonts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _FontOption(
              label: context.tr(key),
              family: family,
              sample: id == AppTheme.madinahFontId ? _sampleUthmani : _sample,
              selected: s.quranFontId == id,
              // خطّي أميري يرسمون الحركات بمستوى ثابت بعيد عن الحرف
              note: id == 'amiri_quran' || id == 'amiri'
                  ? context.tr('qfont_marks_far')
                  : null,
              onTap: () => s.setQuranFontId(id),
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
