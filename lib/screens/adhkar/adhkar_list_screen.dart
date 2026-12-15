import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../data/daily_duas.dart';
import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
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
      title: context.tr('adhkar_reset_title'),
      message: context.tr('adhkar_reset_message', {
        'name': widget.category.titleFor(context.isAr),
      }),
      confirmLabel: context.tr('adhkar_reset_confirm'),
    );
    if (!ok) return;
    setState(() => _progress = {});
    if (mounted) {
      await AppScope.read(
        context,
      ).saveAdhkarProgress(widget.category.id, _progress);
    }
    if (mounted) showSnack(context, context.tr('adhkar_reset_done'));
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
        title: Text(widget.category.titleFor(context.isAr)),
        actions: [
          IconButton(
            tooltip: context.tr('adhkar_reset_title'),
            icon: const Icon(Icons.restart_alt),
            onPressed: _resetAll,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(34),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              context.tr('adhkar_progress', {
                'done': context.num(finished),
                'total': context.num(items.length),
              }),
              style: const TextStyle(color: AppColors.accentSoft, fontSize: 17),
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
            color: done ? AppColors.primarySoft : AppColors.white,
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
                        d.titleFor(context.isAr)!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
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
                            color: AppColors.primaryMid,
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
                        context.tr('adhkar_virtue', {'text': d.virtue}),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.primaryMid,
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
                            tooltip: context.tr('adhkar_share'),
                            icon: const Icon(
                              Icons.share,
                              color: AppColors.primary,
                            ),
                            onPressed: () => ShareService.shareText(
                              btnCtx,
                              '${d.prefix != null && d.instruction == null ? '${d.prefix}\n' : ''}$text',
                              reference: d.quran != null
                                  ? d.quran!.label(context)
                                  : d.source,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: context.tr('adhkar_copy'),
                          icon: const Icon(
                            Icons.copy,
                            color: AppColors.primary,
                          ),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: text));
                            if (context.mounted) {
                              showSnack(context, context.tr('adhkar_copied'));
                            }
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
        color: done ? AppColors.primary : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done)
            const Icon(Icons.check_circle, color: AppColors.accent, size: 22),
          if (done) const SizedBox(width: 6),
          Text(
            done
                ? context.tr('adhkar_done', {'n': context.num(total)})
                : context.tr('adhkar_counter', {
                    'count': context.num(count),
                    'total': context.num(total),
                  }),
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: done ? AppColors.white : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
