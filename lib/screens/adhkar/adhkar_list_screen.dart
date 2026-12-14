import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/common.dart';

/// قائمة أذكار قسم واحد، كل ذكر بيه عداد.
/// اضغط على البطاقة حتى تعدّ، والعداد ينحفظ لحد نهاية اليوم.
class AdhkarListScreen extends StatefulWidget {
  const AdhkarListScreen({super.key, required this.category});
  final AdhkarCategory category;
  @override
  State<AdhkarListScreen> createState() => _AdhkarListScreenState();
}

class _AdhkarListScreenState extends State<AdhkarListScreen> {
  late Map<int, int> _progress;

  @override
  void initState() {
    super.initState();
    _progress = AppScope.read(context).adhkarProgress(widget.category.id);
  }

  String _textOf(Dhikr d) {
    if (d.quran != null) {
      return QuranService.versesText(
        d.quran!.surah,
        d.quran!.from,
        d.quran!.to,
      );
    }
    return d.text ?? '';
  }

  void _tap(int i, Dhikr d) {
    final done = _progress[i] ?? 0;
    if (done >= d.count) return;
    HapticFeedback.lightImpact();
    setState(() => _progress[i] = done + 1);
    if (done + 1 == d.count) HapticFeedback.mediumImpact();
    AppScope.read(context).saveAdhkarProgress(widget.category.id, _progress);
  }

  Future<void> _resetAll() async {
    final ok = await confirmAction(
      context,
      title: 'تصفير العدادات',
      message: 'راح ترجع كل عدادات "${widget.category.title}" إلى صفر. متأكد؟',
      confirmLabel: 'صفّر',
    );
    if (!ok) return;
    setState(() => _progress = {});
    if (mounted) {
      await AppScope.read(
        context,
      ).saveAdhkarProgress(widget.category.id, _progress);
    }
    if (mounted) showSnack(context, 'تم تصفير العدادات');
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.category.items;
    final finished = [
      for (var i = 0; i < items.length; i++)
        if ((_progress[i] ?? 0) >= items[i].count) i,
    ].length;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category.title),
        actions: [
          IconButton(
            tooltip: 'تصفير العدادات',
            icon: const Icon(Icons.restart_alt),
            onPressed: _resetAll,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(34),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'أنجزت ${Arabic.digits(finished)} من ${Arabic.digits(items.length)}',
              style: const TextStyle(color: AppColors.goldLight, fontSize: 17),
            ),
          ),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 10),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final d = items[i];
          final count = _progress[i] ?? 0;
          final done = count >= d.count;
          final text = _textOf(d);
          final isQuran = d.quran != null;
          return Card(
            color: done ? AppColors.greenLight : AppColors.white,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _tap(i, d),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (d.title != null)
                      Text(
                        d.title!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gold,
                        ),
                      ),
                    if (d.instruction != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          d.instruction!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            color: AppColors.textSoft,
                          ),
                        ),
                      ),
                    if (d.prefix != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          d.prefix!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppTheme.quranFont,
                            fontSize: 20,
                            color: AppColors.greenMid,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: isQuran
                            ? AppTheme.quranFont
                            : AppTheme.duaFont,
                        fontSize: isQuran ? 24 : 25,
                        height: isQuran ? 2.0 : 1.9,
                        color: AppColors.text,
                      ),
                    ),
                    if (d.virtue != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'الفضل: ${d.virtue}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.greenMid,
                        ),
                      ),
                    ],
                    if (d.source != null)
                      Text(
                        d.source!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSoft,
                        ),
                      ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        Builder(
                          builder: (btnCtx) => IconButton(
                            tooltip: 'مشاركة',
                            icon: const Icon(
                              Icons.share,
                              color: AppColors.green,
                            ),
                            onPressed: () => ShareService.shareText(
                              btnCtx,
                              '${d.prefix != null && d.instruction == null ? '${d.prefix}\n' : ''}$text',
                              reference: d.quran != null
                                  ? QuranService.reference(
                                      d.quran!.surah,
                                      d.quran!.from,
                                      d.quran!.to,
                                    )
                                  : d.source,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'نسخ',
                          icon: const Icon(Icons.copy, color: AppColors.green),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: text));
                            if (context.mounted) showSnack(context, 'تم النسخ');
                          },
                        ),
                        const Spacer(),
                        _Counter(count: count, total: d.count, done: done),
                      ],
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

class _Counter extends StatelessWidget {
  const _Counter({
    required this.count,
    required this.total,
    required this.done,
  });
  final int count;
  final int total;
  final bool done;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: done ? AppColors.green : AppColors.goldLight,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done)
            const Icon(Icons.check_circle, color: AppColors.gold, size: 22),
          if (done) const SizedBox(width: 6),
          Text(
            done
                ? 'تم (${Arabic.digits(total)})'
                : '${Arabic.digits(count)} من ${Arabic.digits(total)}',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: done ? AppColors.white : AppColors.green,
            ),
          ),
        ],
      ),
    );
  }
}
