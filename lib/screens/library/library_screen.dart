import 'package:material_ui/material_ui.dart';

import '../../config/library_config.dart';
import '../../config/media_config.dart';
import '../../l10n/strings.dart';
import '../../services/library_api.dart';
import '../../services/quran_service.dart';
import '../../services/quran_text_api.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// المكتبة: السيرة النبوية، كتب الحديث والرقائق، والتفاسير المشهورة والنادرة.
/// كل شي ينفتح بالنت أول مرة وينحفظ، والتنزيل الكامل اختياري بضغطة وحدة.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('library_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              context.tr('library_hint'),
              style: TextStyle(fontSize: 15, color: AppColors.textSoft),
            ),
          ),
          SectionTitle(context.tr('lib_seerah'), icon: Icons.mosque_rounded),
          for (final b in LibraryConfig.seerah)
            _BookTile(
              book: b,
              onTap: () => open(BookReaderScreen(book: b)),
            ),
          SectionTitle(
            context.tr('lib_books'),
            icon: Icons.local_library_rounded,
          ),
          for (final b in LibraryConfig.books)
            _BookTile(
              book: b,
              onTap: () => open(BookReaderScreen(book: b)),
            ),
          SectionTitle(
            context.tr('lib_tafsirs'),
            icon: Icons.auto_stories_rounded,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text(
              context.tr('lib_tafsirs_hint'),
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
          for (final t in [...MediaConfig.tafsirs, ...LibraryConfig.tafsirs])
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: ListTile(
                leading: Icon(
                  Icons.menu_book_rounded,
                  color: AppColors.primary,
                ),
                title: Text(
                  context.isAr ? t.nameAr : t.nameEn,
                  style: const TextStyle(fontSize: 18),
                ),
                subtitle: Text(t.author),
                trailing: const GoChevron(),
                onTap: () => open(TafsirBookScreen(edition: t)),
              ),
            ),
          const SourceNote(textKey: 'lib_sources'),
        ],
      ),
    );
  }
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.book, required this.onTap});
  final LibraryBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: ListTile(
        leading: Icon(Icons.book_rounded, color: AppColors.accent, size: 30),
        title: Text(
          context.isAr ? book.nameAr : book.nameEn,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(context.isAr ? book.authorAr : book.authorEn),
        trailing: const GoChevron(),
        onTap: onTap,
      ),
    );
  }
}

/// شريط التنزيل: الحجم المحفوظ، زر تنزيل بضغطة وحدة مع شريط تقدم، وزر مسح
class DownloadBar extends StatefulWidget {
  const DownloadBar({
    super.key,
    required this.name,
    required this.isDownloaded,
    required this.sizeMb,
    required this.download,
    required this.delete,
    this.hintKey,
  });
  final String name;
  final Future<bool> Function() isDownloaded;
  final Future<double> Function() sizeMb;

  /// يبلش التنزيل ويبلّغ بالتقدم (٠ لـ ١، أو null لو ما معروف)
  final Future<void> Function(
    void Function(double? p, String label) progress,
    bool Function() cancelled,
  )
  download;
  final Future<void> Function() delete;
  final String? hintKey;

  @override
  State<DownloadBar> createState() => _DownloadBarState();
}

class _DownloadBarState extends State<DownloadBar> {
  bool _done = false;
  double _mb = 0;
  bool _busy = false;
  bool _stop = false;
  double? _p;
  String _label = '';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final d = await widget.isDownloaded().catchError((_) => false);
    final mb = await widget.sizeMb().catchError((_) => 0.0);
    if (mounted) {
      setState(() {
        _done = d;
        _mb = mb;
      });
    }
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _stop = false;
      _p = null;
      _label = '';
    });
    var ok = true;
    try {
      await widget.download((p, label) {
        if (mounted) {
          setState(() {
            _p = p;
            _label = label;
          });
        }
      }, () => _stop || !mounted);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!_stop) {
      showSnack(
        context,
        context.tr(ok ? 'lib_downloaded_all' : 'lib_download_failed'),
      );
    }
    _refresh();
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: context.tr('lib_delete_title', {'name': widget.name}),
      message: context.tr('lib_delete_msg'),
      confirmLabel: context.tr('confirm_yes'),
      cancelLabel: context.tr('confirm_no'),
    );
    if (!ok) return;
    await widget.delete();
    if (!mounted) return;
    showSnack(context, context.tr('lib_deleted'));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final mbText = _mb.toStringAsFixed(_mb < 10 ? 1 : 0);
    return Card(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  _done ? Icons.offline_pin_rounded : Icons.cloud_outlined,
                  color: _done ? AppColors.primary : AppColors.textSoft,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _done
                        ? context.tr('lib_offline_ready', {
                            'mb': context.num(mbText),
                          })
                        : _mb > 0
                        ? context.tr('lib_saved', {'mb': context.num(mbText)})
                        : context.tr('lib_not_saved'),
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
            if (widget.hintKey != null && !_done) ...[
              const SizedBox(height: 4),
              Text(
                context.tr(widget.hintKey!),
                style: TextStyle(fontSize: 13, color: AppColors.textSoft),
              ),
            ],
            const SizedBox(height: 10),
            if (_busy) ...[
              LinearProgressIndicator(value: _p, minHeight: 8),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: Text(_label)),
                  TextButton(
                    onPressed: () => setState(() => _stop = true),
                    child: Text(context.tr('lib_stop')),
                  ),
                ],
              ),
            ] else
              Row(
                children: [
                  if (!_done)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _download,
                        icon: const Icon(Icons.download_rounded),
                        label: Text(context.tr('lib_download')),
                      ),
                    ),
                  if (!_done && _mb > 0) const SizedBox(width: 8),
                  if (_mb > 0)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(context.tr('lib_delete')),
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

/// حجم خط القراءة بالمكتبة (يبقى طول ما التطبيق مفتوح)
double _readSize = 20;

class _SizeButtons extends StatelessWidget {
  const _SizeButtons({required this.onChanged});
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: context.tr('lib_text_size'),
          icon: const Icon(Icons.text_decrease),
          onPressed: () {
            _readSize = (_readSize - 2).clamp(14, 40);
            onChanged();
          },
        ),
        IconButton(
          tooltip: context.tr('lib_text_size'),
          icon: const Icon(Icons.text_increase),
          onPressed: () {
            _readSize = (_readSize + 2).clamp(14, 40);
            onChanged();
          },
        ),
      ],
    );
  }
}

/// قراءة كتاب: نص الصفحة وتحته فصولها
class BookReaderScreen extends StatefulWidget {
  const BookReaderScreen({super.key, required this.book, this.title});
  final LibraryBook book;

  /// عنوان الصفحة؛ لو فارغ نفتح أول الكتاب
  final String? title;
  @override
  State<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<BookReaderScreen> {
  late Future<BookPage> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = widget.title == null
        ? LibraryApi.first(widget.book)
        : LibraryApi.page(widget.book, widget.title!);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.book;
    final name = context.isAr ? b.nameAr : b.nameEn;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(
          widget.title == null ? name : LibraryApi.label(widget.title!),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [_SizeButtons(onChanged: () => setState(() {}))],
      ),
      body: FutureBuilder<BookPage>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return NetErrorView(onRetry: () => setState(_load));
          }
          final p = snap.data!;
          return ListView(
            padding: const EdgeInsets.only(bottom: 30),
            children: [
              if (widget.title == null)
                DownloadBar(
                  name: name,
                  isDownloaded: () => LibraryApi.isDownloaded(b),
                  sizeMb: () => LibraryApi.sizeMb(b),
                  download: (progress, cancelled) async {
                    // النص نجهزه قبل التنزيل حتى ما نحتاج الشاشة بعدين
                    final tpl = context.tr('lib_downloading', {
                      'n': '{n}',
                      'm': '{m}',
                    });
                    final ar = context.isAr;
                    String d(int x) => ar ? Arabic.digits(x) : '$x';
                    await LibraryApi.downloadBook(
                      b,
                      cancelled: cancelled,
                      onProgress: (done, found) => progress(
                        found > 0 ? done / found : null,
                        tpl
                            .replaceAll('{n}', d(done))
                            .replaceAll('{m}', d(found)),
                      ),
                    );
                  },
                  delete: () => LibraryApi.delete(b),
                ),
              // حصن المسلم: كتاب له حقوق، يُنشر بإذن المؤلف للتوزيع المجاني
              // دون تعديل (أحمد ٢٦ ك١ البند ٥: «موافق»)
              if (b.id == 'hisn')
                Padding(
                  key: const ValueKey('hisn_permission'),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  child: Text(
                    'يُنشر بإذن المؤلف للتوزيع المجاني دون تعديل',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (p.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                  child: SelectableText(
                    p.text,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                      fontFamily: AppTheme.uiFont,
                      fontSize: _readSize,
                      height: 1.9,
                    ),
                  ),
                ),
              if (p.chapters.isNotEmpty) ...[
                SectionTitle(
                  context.tr('lib_chapters'),
                  icon: Icons.list_rounded,
                ),
                for (final c in p.chapters)
                  ListTile(
                    title: Text(
                      LibraryApi.label(c),
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontSize: 17),
                    ),
                    trailing: const GoChevron(),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BookReaderScreen(book: b, title: c),
                      ),
                    ),
                  ),
              ],
              if (p.text.isEmpty && p.chapters.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    context.tr('lib_open_failed'),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SourceNote(textKey: 'lib_source_books'),
            ],
          );
        },
      ),
    );
  }
}

/// تفسير وحد: تنزيله، تعيينه كتفسير نافذة الآية، وقائمة السور
class TafsirBookScreen extends StatelessWidget {
  const TafsirBookScreen({super.key, required this.edition});
  final TextEdition edition;

  @override
  Widget build(BuildContext context) {
    final e = edition;
    final name = context.isAr ? e.nameAr : e.nameEn;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(name, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Text(
              e.author,
              style: TextStyle(fontSize: 15, color: AppColors.textSoft),
            ),
          ),
          DownloadBar(
            name: name,
            hintKey: LibraryConfig.bigTafsirs.contains(e.id) ? 'lib_big' : null,
            isDownloaded: () => QuranTextApi.isDownloaded(e.id),
            sizeMb: () => QuranTextApi.editionSizeMb(e.id),
            download: (progress, cancelled) async {
              final labels = [
                for (var n = 1; n <= 114; n++)
                  context.tr('lib_downloading', {
                    'n': context.num(n),
                    'm': context.num(114),
                  }),
              ];
              for (var n = 1; n <= 114; n++) {
                if (cancelled()) return;
                await QuranTextApi.surah(e.id, n);
                progress(n / 114, labels[n - 1]);
              }
            },
            delete: () => QuranTextApi.deleteEdition(e.id),
          ),
          SectionTitle(context.tr('lib_pick_surah'), icon: Icons.list_rounded),
          for (final su in QuranService.surahs)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  context.num(su.number),
                  style: TextStyle(color: AppColors.primary),
                ),
              ),
              title: Text(context.surahName(su.number, su.name)),
              trailing: const GoChevron(),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      TafsirSurahScreen(edition: e, surah: su.number),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// تفسير سورة كاملة: الآية وتحتها شرحها
class TafsirSurahScreen extends StatefulWidget {
  const TafsirSurahScreen({
    super.key,
    required this.edition,
    required this.surah,
  });
  final TextEdition edition;
  final int surah;
  @override
  State<TafsirSurahScreen> createState() => _TafsirSurahScreenState();
}

class _TafsirSurahScreenState extends State<TafsirSurahScreen> {
  late Future<List<String>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _future = QuranTextApi.surah(widget.edition.id, widget.surah);

  @override
  Widget build(BuildContext context) {
    final su = QuranService.surah(widget.surah);
    final e = widget.edition;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.surahName(su.number, su.name)),
        actions: [_SizeButtons(onChanged: () => setState(() {}))],
      ),
      body: FutureBuilder<List<String>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return NetErrorView(onRetry: () => setState(_load));
          }
          final list = snap.data!;
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 30),
            itemCount: su.ayahCount + 1,
            itemBuilder: (_, i) {
              if (i == su.ayahCount) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    context.tr('edition_credit', {
                      'name': QuranTextApi.credit(e),
                    }),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                  ),
                );
              }
              final n = i + 1;
              final group = QuranTextApi.groupStart(list, n);
              final text = group == null && n <= list.length ? list[n - 1] : '';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        AppTheme.qt('${su.verses[i]} ﴿${context.num(n)}﴾'),
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.quranFont,
                          fontFamilyFallback: AppTheme.quranFallback,
                          fontSize: 22,
                          height: 2,
                        ),
                      ),
                      const Divider(),
                      if (group != null)
                        Text(
                          context.tr('lib_with_prev', {
                            'n': context.num(group),
                          }),
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSoft,
                          ),
                        )
                      else
                        SelectableText(
                          text.isEmpty ? '—' : text,
                          textDirection: e.isRtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          textAlign: TextAlign.justify,
                          style: TextStyle(fontSize: _readSize, height: 1.8),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
