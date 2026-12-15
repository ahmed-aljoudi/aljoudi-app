import 'package:material_ui/material_ui.dart';

import '../../config/media_config.dart';
import '../../l10n/strings.dart';
import '../../services/quran_text_api.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';

/// نافذة الآية: النص، التفسير الميسّر، ترجمة المعاني، مشاركة ونسخ
class VerseSheet extends StatefulWidget {
  const VerseSheet({
    super.key,
    required this.surah,
    required this.ayah,
    required this.text,
    required this.reference,
    required this.onShare,
    required this.onCopy,
  });
  final int surah;
  final int ayah;
  final String text;
  final String reference;
  final Future<void> Function(BuildContext btnCtx) onShare;
  final Future<void> Function() onCopy;

  @override
  State<VerseSheet> createState() => _VerseSheetState();
}

enum _Tab { verse, tafsir, translation }

class _VerseSheetState extends State<VerseSheet> {
  _Tab _tab = _Tab.verse;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final maxH = MediaQuery.of(context).size.height * 0.45;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.reference,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<_Tab>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: _Tab.verse,
                  label: Text(context.tr('verse_tab')),
                ),
                ButtonSegment(
                  value: _Tab.tafsir,
                  label: Text(context.tr('tafsir_tab')),
                ),
                ButtonSegment(
                  value: _Tab.translation,
                  label: Text(context.tr('translation_tab')),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (v) => setState(() => _tab = v.first),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxH),
              child: SingleChildScrollView(
                child: switch (_tab) {
                  _Tab.verse => Text(
                    widget.text,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontFamily: AppTheme.quranFont,
                      fontSize: 24,
                      height: 2,
                    ),
                  ),
                  _Tab.tafsir => _EditionText(
                    key: ValueKey('t${s.tafsirId}'),
                    editions: MediaConfig.tafsirs,
                    selected: s.tafsirId,
                    onSelect: s.setTafsirId,
                    surah: widget.surah,
                    ayah: widget.ayah,
                  ),
                  _Tab.translation => _EditionText(
                    key: ValueKey('r${s.translationId}'),
                    editions: MediaConfig.translations,
                    selected: s.translationId,
                    onSelect: s.setTranslationId,
                    surah: widget.surah,
                    ayah: widget.ayah,
                  ),
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Builder(
                    builder: (btnCtx) => FilledButton.icon(
                      onPressed: () => widget.onShare(btnCtx),
                      icon: const Icon(Icons.share),
                      label: Text(context.tr('share_verse')),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onCopy,
                    icon: const Icon(Icons.copy),
                    label: Text(context.tr('copy_verse')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// نص التفسير أو الترجمة، مع اختيار النسخة. ينجاب من النت أول مرة ويتخزن.
class _EditionText extends StatefulWidget {
  const _EditionText({
    super.key,
    required this.editions,
    required this.selected,
    required this.onSelect,
    required this.surah,
    required this.ayah,
  });
  final List<TextEdition> editions;
  final String selected;
  final Future<void> Function(String) onSelect;
  final int surah;
  final int ayah;
  @override
  State<_EditionText> createState() => _EditionTextState();
}

class _EditionTextState extends State<_EditionText> {
  late Future<String> _future;

  TextEdition get _edition => widget.editions.firstWhere(
    (e) => e.id == widget.selected,
    orElse: () => widget.editions.first,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = QuranTextApi.ayah(_edition.id, widget.surah, widget.ayah);
  }

  @override
  Widget build(BuildContext context) {
    final e = _edition;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.editions.length > 1)
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final x in widget.editions)
                ChoiceChip(
                  label: Text(context.isAr ? x.nameAr : x.nameEn),
                  selected: x.id == e.id,
                  onSelected: (_) => widget.onSelect(x.id),
                ),
            ],
          ),
        const SizedBox(height: 10),
        FutureBuilder<String>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError || (snap.data ?? '').isEmpty) {
              return Column(
                children: [
                  Text(
                    context.tr('text_needs_net'),
                    textAlign: TextAlign.center,
                  ),
                  TextButton.icon(
                    onPressed: () => setState(_load),
                    icon: const Icon(Icons.refresh),
                    label: Text(context.tr('retry')),
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  snap.data!,
                  textDirection: e.isRtl
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  textAlign: e.isRtl ? TextAlign.right : TextAlign.left,
                  style: const TextStyle(fontSize: 19, height: 1.7),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('edition_credit', {'name': e.author}),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSoft,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
