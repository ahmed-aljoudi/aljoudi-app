import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/hadith_api.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../quran/ayah_card_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// موسوعة الأحاديث: الأقسام الرئيسية
class HadithHomeScreen extends StatelessWidget {
  const HadithHomeScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const HadithCategoryScreen(parentId: null, title: null);
}

/// أقسام فرعية لقسم معيّن (أو الرئيسية إذا [parentId] فارغ)
class HadithCategoryScreen extends StatefulWidget {
  const HadithCategoryScreen({super.key, required this.parentId, this.title});
  final String? parentId;
  final String? title;
  @override
  State<HadithCategoryScreen> createState() => _HadithCategoryScreenState();
}

class _HadithCategoryScreenState extends State<HadithCategoryScreen> {
  Future<List<HadithCategory>>? _future;
  late String _lang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lang = HadithApi.langFor(context.lang);
    _future ??= HadithApi.categories(_lang);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(widget.title ?? context.tr('hadith_title'))),
      body: FutureBuilder<List<HadithCategory>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return NetErrorView(
              onRetry: () => setState(() {
                _future = HadithApi.categories(_lang);
              }),
            );
          }
          final all = snap.data!;
          final children = all
              .where((c) => c.parentId == widget.parentId)
              .toList();
          return ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              if (widget.parentId == null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                  child: Text(
                    context.tr('hadith_intro'),
                    style: TextStyle(fontSize: 16, color: AppColors.textSoft),
                  ),
                ),
              if (widget.parentId != null)
                Card(
                  color: AppColors.primarySoft,
                  child: ListTile(
                    leading: Icon(
                      Icons.format_list_bulleted,
                      color: AppColors.primary,
                    ),
                    title: Text(context.tr('hadith_all_in_section')),
                    trailing: const GoChevron(),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HadithListScreen(
                          categoryId: widget.parentId!,
                          title: widget.title ?? '',
                        ),
                      ),
                    ),
                  ),
                ),
              for (final c in children)
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.menu_book_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      c.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      context.tr('hadith_count', {'n': context.num(c.count)}),
                    ),
                    trailing: const GoChevron(),
                    onTap: () {
                      final hasSub = all.any((x) => x.parentId == c.id);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => hasSub
                              ? HadithCategoryScreen(
                                  parentId: c.id,
                                  title: c.title,
                                )
                              : HadithListScreen(
                                  categoryId: c.id,
                                  title: c.title,
                                ),
                        ),
                      );
                    },
                  ),
                ),
              const SourceNote(textKey: 'source_hadeethenc'),
            ],
          );
        },
      ),
    );
  }
}

/// قائمة أحاديث قسم معيّن، تنجاب ٢٠ ٢٠
class HadithListScreen extends StatefulWidget {
  const HadithListScreen({
    super.key,
    required this.categoryId,
    required this.title,
  });
  final String categoryId;
  final String title;
  @override
  State<HadithListScreen> createState() => _HadithListScreenState();
}

class _HadithListScreenState extends State<HadithListScreen> {
  final List<HadithSummary> _items = [];
  int _page = 0;
  int _last = 1;
  bool _loading = false;
  bool _error = false;
  late String _lang;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _lang = HadithApi.langFor(context.lang);
    _more();
  }

  Future<void> _more() async {
    if (_loading || _page >= _last) return;
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final p = await HadithApi.list(_lang, widget.categoryId, _page + 1);
      _items.addAll(p.items);
      _page = p.page;
      _last = p.lastPage;
    } catch (_) {
      _error = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(widget.title)),
      body: _items.isEmpty && _error
          ? NetErrorView(onRetry: _more)
          : NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.pixels > n.metrics.maxScrollExtent - 300) _more();
                return false;
              },
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: _items.length + 1,
                itemBuilder: (context, i) {
                  if (i == _items.length) {
                    return Padding(
                      padding: const EdgeInsets.all(18),
                      child: Center(
                        child: _loading
                            ? const CircularProgressIndicator()
                            : _error
                            ? TextButton(
                                onPressed: _more,
                                child: Text(context.tr('retry')),
                              )
                            : const SizedBox.shrink(),
                      ),
                    );
                  }
                  final h = _items[i];
                  return Card(
                    child: ListTile(
                      title: Text(h.title, style: const TextStyle(height: 1.5)),
                      trailing: const GoChevron(),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HadithDetailScreen(id: h.id),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

/// الحديث كامل: النص، الدرجة، التخريج، الشرح، الفوائد، معاني الكلمات
class HadithDetailScreen extends StatefulWidget {
  const HadithDetailScreen({super.key, required this.id});
  final String id;
  @override
  State<HadithDetailScreen> createState() => _HadithDetailScreenState();
}

class _HadithDetailScreenState extends State<HadithDetailScreen> {
  Future<HadithDetail>? _future;
  late String _lang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lang = HadithApi.langFor(context.lang);
    _future ??= HadithApi.one(_lang, widget.id);
  }

  Widget _section(String title, Widget child) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('hadith_title'))),
      body: FutureBuilder<HadithDetail>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return NetErrorView(
              onRetry: () => setState(() {
                _future = HadithApi.one(_lang, widget.id);
              }),
            );
          }
          final h = snap.data!;
          final showAr =
              _lang != 'ar' && h.textAr.isNotEmpty && h.textAr != h.text;
          const body = TextStyle(fontSize: 17, height: 1.8);
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Card(
                color: AppColors.primarySoft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showAr)
                        Text(
                          h.textAr,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 21,
                            height: 1.9,
                          ),
                        ),
                      if (showAr) const Divider(height: 22),
                      Text(
                        h.text,
                        style: TextStyle(
                          fontFamily: _lang == 'ar' ? 'Amiri' : null,
                          fontSize: _lang == 'ar' ? 21 : 18,
                          height: 1.9,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (h.grade.isNotEmpty)
                            Chip(
                              avatar: Icon(
                                Icons.verified,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              label: Text(h.grade),
                            ),
                          if (h.attribution.isNotEmpty)
                            Chip(label: Text(h.attribution)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (h.explanation.isNotEmpty)
                _section(
                  context.tr('hadith_explanation'),
                  Text(h.explanation, style: body),
                ),
              if (h.hints.isNotEmpty)
                _section(
                  context.tr('hadith_benefits'),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final x in h.hints)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text('• $x', style: body),
                        ),
                    ],
                  ),
                ),
              if (h.words.isNotEmpty)
                _section(
                  context.tr('hadith_words'),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final w in h.words)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${w.word}: ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextSpan(text: w.meaning),
                              ],
                            ),
                            style: body,
                          ),
                        ),
                    ],
                  ),
                ),
              if (h.reference.isNotEmpty)
                _section(
                  context.tr('hadith_reference'),
                  Text(
                    h.reference,
                    style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (btnCtx) => FilledButton.icon(
                          onPressed: () => ShareService.shareText(
                            btnCtx,
                            h.text,
                            reference: [
                              h.attribution,
                              h.grade,
                            ].where((e) => e.isNotEmpty).join(' • '),
                          ),
                          icon: const Icon(Icons.share),
                          label: Text(context.tr('share')),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(
                              text:
                                  '${h.text}\n[${h.attribution} • ${h.grade}]',
                            ),
                          );
                          if (context.mounted) {
                            showSnack(context, context.tr('copied'));
                          }
                        },
                        icon: const Icon(Icons.copy),
                        label: Text(context.tr('copy')),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // أحمد ٣١ ك١: «شارك كصورة» ويا المصدر دائمًا
                    IconButton.outlined(
                      key: const ValueKey('hadith_image'),
                      tooltip: context.tr('share_as_image'),
                      icon: const Icon(Icons.image_rounded),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AyahCardScreen(
                            text: h.text,
                            reference: [
                              h.attribution,
                              h.grade,
                            ].where((e) => e.isNotEmpty).join(' • '),
                            quran: false,
                            hadith: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SourceNote(textKey: 'source_hadeethenc'),
            ],
          );
        },
      ),
    );
  }
}
