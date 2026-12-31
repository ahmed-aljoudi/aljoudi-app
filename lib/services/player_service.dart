import 'dart:async';
import 'dart:convert';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodCall;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/ayah_reciters.dart';
import 'audio_downloads.dart';
import 'ayat_timing.dart';
import 'ayah_audio_store.dart';
import 'media_api.dart';
import 'quran_service.dart';
import 'sleep_timer.dart';

/// اللي شغّال هسه (يظهر بشريط التشغيل الصغير تحت)
class NowPlaying {
  final String title;
  final String subtitle;
  final bool isLive;
  final int? reciterId;
  final int? surah;
  const NowPlaying(
    this.title,
    this.subtitle, {
    this.isLive = false,
    this.reciterId,
    this.surah,
  });
}

/// مشغّل الصوت الوحيد بالتطبيق: التلاوات والإذاعات.
/// يشتغل بالخلفية والشاشة مطفية، ويطلع أزرار التحكم بالإشعار.
class PlayerService {
  PlayerService._();

  static final AudioPlayer player = AudioPlayer();
  static final ValueNotifier<NowPlaying?> now = ValueNotifier(null);
  static List<int> _queueSurahs = const [];
  static Reciter? _reciter;
  static StreamSubscription<int?>? _indexSub;
  static bool _ready = false;

  /// الآية اللي تنقرى هسه بالتلاوة آية بآية (حتى تتلوّن بالمصحف)
  static final ValueNotifier<(int, int)?> playingAyah = ValueNotifier(null);

  /// الصوت شغّال هسه (مو موقّف). الموقّف ما يحسب استماع، حتى ترجع القراءة
  /// تحفظ «آخر صفحة» وتبين المصحف اللي يقرا بيه
  static final ValueNotifier<bool> isPlaying = ValueNotifier(false);

  /// الرابط اللي شغّلته playUrl (حتى زر «اسمع التفسير» يعرف إنه هو اللي شغّال)
  static final ValueNotifier<String?> playingUrl = ValueNotifier(null);
  static List<(int, int)?> _queueAyahs = const [];
  static void Function(int surah, int ayah)? onAyahHeard;

  /// الاستماع الطويل (للآخر أو المصحف كله) ينقسم سورة سورة، وهذا الباقي
  static _RangeCont? _cont;

  /// نحفظ وين وقف بس للاستماع ويا المصحف (مو للحفظ والتكرار)
  static String? _resumeAyahReciter;
  static Moshaf? _moshaf;
  static StreamSubscription<Duration>? _posSub;
  static DateTime _lastPosSave = DateTime.fromMillisecondsSinceEpoch(0);

  /// مفتاح «وين وقف» بالإعدادات
  static const String lastKey = 'listenLast';

  /// يحفظ وين وصلت التلاوة هسه، ويرجّع شلون نرجّعها من نفس المكان
  /// (يتسجّل بكل تشغيل تلاوة)
  static Future<void> Function() Function()? _snap;

  /// بعد التفسير الصوتي: التلاوة ترجع من نفس الآية (أحمد ٢٥ ك١: «اية ٤٠
  /// ادوس عل تفسير يرجع من الاول»)
  static Future<void> Function()? _afterTafsir;
  static String? _tafsirUrl;

  static Future<void>? _initing;

  /// تجهيز المشغّل مرة وحدة (اللي يطلبه بعدين ينتظر نفس التجهيز)
  static Future<void> init() {
    if (_ready || kIsWeb) return Future.value();
    return _initing ??= _init();
  }

  static Future<void> _init() async {
    try {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'com.aljoodi.app.audio',
        androidNotificationChannelName: 'التلاوات',
        androidNotificationOngoing: true,
      );
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
      _indexSub = player.currentIndexStream.listen(_onIndex);
      _posSub = player.positionStream.listen(_onPosition);
      player.playingStream.listen((p) => isPlaying.value = p);
      player.processingStateStream.listen((st) {
        // الاستماع الطويل: خلصت السورة، نكمل اللي بعدها
        if (st == ProcessingState.completed && _cont != null) {
          final c = _cont!;
          _cont = null;
          // مؤقت النوم على «نهاية السورة»: ما نكمل السورة اللي بعدها
          // (يخلص مثل نهاية التلاوة، ومكان الاستماع محفوظ)
          if (SleepTimer.takeEndOfSurah()) {
            playingAyah.value = null;
            playingUrl.value = null;
            now.value = null;
            return;
          }
          unawaited(
            playRange(
              c.reciter,
              c.fromS,
              1,
              c.toS,
              c.toA,
              speed: c.speed,
              saveData: c.saveData,
              resume: c.resume,
            ).catchError((_) {}),
          );
          return;
        }
        // خلص التفسير الصوتي: التلاوة ترجع من نفس الآية
        if (st == ProcessingState.completed &&
            _tafsirUrl != null &&
            playingUrl.value == _tafsirUrl) {
          unawaited(endTafsir());
          return;
        }
        // خلصت التلاوة: الشريط يختفي وحده
        if (st == ProcessingState.completed) {
          playingAyah.value = null;
          playingUrl.value = null;
          now.value = null;
        }
      });
      _ready = true;
    } catch (e) {
      debugPrint('player init: $e');
      _initing = null;
    }
  }

  /// للاختبار: يمثّل وصول المشغّل لآية بقائمة آيات
  @visibleForTesting
  static void debugHear(
    List<(int, int)?> queue,
    int i, {
    String? resumeReciter,
  }) {
    _queueAyahs = queue;
    _resumeAyahReciter = resumeReciter;
    _onIndex(i);
  }

  static void _onIndex(int? i) {
    if (_queueAyahs.isNotEmpty) {
      final a = (i != null && i < _queueAyahs.length) ? _queueAyahs[i] : null;
      playingAyah.value = a;
      if (a != null) {
        final rid = _resumeAyahReciter;
        // مكان الاستماع يتحفظ من الاستماع بس، مو من «اسمع الآية» وهو يقرا
        // (أحمد ٢٤ ك١: القراءة والاستماع كل واحد مكانه وحده)
        if (rid != null) {
          onAyahHeard?.call(a.$1, a.$2);
          unawaited(
            _saveLast({'type': 'ayah', 'reciter': rid, 's': a.$1, 'a': a.$2}),
          );
        }
      }
      return;
    }
    final r = _reciter;
    if (i == null || r == null || i >= _queueSurahs.length) return;
    final surah = _queueSurahs[i];
    // تلوين الآية وقلب الصفحة ويا السورة الكاملة، إذا عنده توقيت
    playingAyah.value = null;
    unawaited(_loadTiming(surah));
    now.value = NowPlaying(
      'سورة ${QuranService.surah(surah).name}',
      r.name,
      reciterId: r.id,
      surah: surah,
    );
    _saveSurahSession(surah, Duration.zero);
  }

  static void _saveSurahSession(int surah, Duration pos) {
    final r = _reciter;
    final m = _moshaf;
    if (r == null || m == null) return;
    unawaited(
      _saveLast({
        'type': 'surah',
        'reciter': r.id,
        'moshaf': m.id,
        's': surah,
        'ms': pos.inMilliseconds,
      }),
    );
  }

  /// كل ربع دقيقة نحفظ وين وصل بالسورة (حتى يكمل منها بعدين)
  /// توقيت آيات السورة الشغّالة (إذا القارئ عنده توقيت): (السورة، الآيات)
  static (int, List<(int, int, int)>)? _timed;

  /// للاختبار: يمثّل توقيت سورة شغّالة
  @visibleForTesting
  static void debugTimed(int surah, List<(int, int, int)> t, Duration p) {
    _timed = (surah, t);
    _followTiming(p);
  }

  static void _followTiming(Duration p) {
    final t = _timed;
    if (t == null) return;
    final a = AyatTiming.ayahAt(t.$2, p.inMilliseconds);
    final v = a == null ? null : (t.$1, a);
    if (playingAyah.value != v) playingAyah.value = v;
  }

  static int? _timingWant;

  static Future<void> _loadTiming(int surah) async {
    final m = _moshaf;
    _timed = null;
    _timingWant = surah;
    if (m == null) return;
    final t = await AyatTiming.forSurah(m.server, surah);
    // ما تبدلت السورة أو المصحف وإحنا نجيب
    if (t.isEmpty || _moshaf != m || _timingWant != surah) return;
    _timed = (surah, t);
    _followTiming(player.position);
  }

  static void _onPosition(Duration p) {
    _saveTafsirSpot(p);
    final i = player.currentIndex;
    if (_reciter == null || i == null || i >= _queueSurahs.length) return;
    _followTiming(p);
    final now = DateTime.now();
    if (now.difference(_lastPosSave).inSeconds < 15) return;
    _lastPosSave = now;
    _saveSurahSession(_queueSurahs[i], p);
  }

  static Future<void> _saveLast(Map<String, Object> m) async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = jsonEncode(m);
      await p.setString(lastKey, raw);
      // كل قسم مكانه وحده: «مع المصحف» (آية) و«صوت فقط» (سورة)
      // (أحمد ٢٥ ك١: «خصوصية الصوت كل قسم لوحده»)
      await p.setString('${lastKey}_${m['type']}', raw);
    } catch (_) {}
  }

  /// وين وقف آخر مرة (null إذا ما سمع شي قبل). [type]: 'ayah' مكان
  /// «مع المصحف» بس، 'surah' مكان «صوت فقط» بس، null آخر شي سمعه
  static Future<Map<String, dynamic>?> lastSession({String? type}) async {
    try {
      final p = await SharedPreferences.getInstance();
      Map<String, dynamic>? read(String k) {
        final raw = p.getString(k);
        if (raw == null) return null;
        return (jsonDecode(raw) as Map).cast<String, dynamic>();
      }

      if (type == null) return read(lastKey);
      final own = read('${lastKey}_$type');
      if (own != null) return own;
      // من قبل ١.١٤.٤ كان مكان واحد: ينفع إذا هو من نفس القسم
      final old = read(lastKey);
      return old?['type'] == type ? old : null;
    } catch (_) {
      return null;
    }
  }

  /// «صوت فقط» شغّال هسه (سورة كاملة، مو تفسير ولا إذاعة ولا ويا المصحف)
  static bool get audioOnlyOn =>
      _reciter != null &&
      _queueSurahs.isNotEmpty &&
      playingUrl.value == null &&
      now.value?.isLive == false;

  /// يكمل «صوت فقط» من وين وقف (لمربع شاشة القفل). false = ما اكو مكان
  static Future<bool> resumeAudioOnly() async {
    final m = await lastSession(type: 'surah');
    if (m == null) return false;
    try {
      final all = await MediaApi.reciters();
      final r = all.where((x) => x.id == m['reciter']).firstOrNull;
      if (r == null) return false;
      final mo =
          r.moshafs.where((x) => x.id == m['moshaf']).firstOrNull ??
          r.defaultMoshaf;
      await playSurah(
        r,
        mo,
        (m['s'] as num?)?.toInt() ?? 1,
        at: Duration(milliseconds: (m['ms'] as num?)?.toInt() ?? 0),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// أي تشغيل ثاني يوقف الاستماع الطويل وحفظ مكانه
  static void _resetLong() {
    _keepGen++; // أي تشغيل ثاني يوقف حفظ الآيات القديم
    _tafsirSec = null;
    playingUrl.value = null;
    _timed = null;
    _timingWant = null;
    _cont = null;
    _resumeAyahReciter = null;
    _moshaf = null;
  }

  /// يشغّل سورة، ويكمل بالسور اللي بعدها تلقائياً
  static Future<void> playSurah(
    Reciter reciter,
    Moshaf moshaf,
    int surah, {
    Duration at = Duration.zero,
  }) async {
    await init();
    _resetLong();
    _moshaf = moshaf;
    final list = moshaf.surahs.toList()..sort();
    final start = list.indexOf(surah);
    if (start < 0) throw StateError('surah not available');
    _reciter = reciter;
    _queueSurahs = list;
    _queueAyahs = const [];
    playingAyah.value = null;
    // السور المنزّلة تشتغل من الجهاز بدون نت
    final local = await AudioDownloads.downloaded(reciter.id, moshaf);
    final sources = <AudioSource>[];
    for (final s in list) {
      final path = local.contains(s)
          ? await AudioDownloads.localPath(reciter.id, moshaf, s)
          : null;
      sources.add(
        AudioSource.uri(
          path != null ? Uri.file(path) : Uri.parse(moshaf.surahUrl(s)),
          tag: MediaItem(
            id: '${moshaf.id}_$s',
            title: 'سورة ${QuranService.surah(s).name}',
            artist: reciter.name,
            album: moshaf.name,
          ),
        ),
      );
    }
    _onIndex(start);
    _snap = () {
      final i = player.currentIndex ?? start;
      final cur = i < list.length ? list[i] : surah;
      final pos = player.position;
      return () => playSurah(reciter, moshaf, cur, at: pos);
    };
    _tafsirUrl = null;
    await player.setLoopMode(LoopMode.off);
    await player.setSpeed(1);
    await player.setAudioSources(
      sources,
      initialIndex: start,
      initialPosition: at,
    );
    unawaited(player.play());
  }

  /// يشغّل بث مباشر (إذاعة)
  static Future<void> playLive(LiveStation station) async {
    await init();
    _resetLong();
    _snap = null;
    _reciter = null;
    _queueSurahs = const [];
    _queueAyahs = const [];
    playingAyah.value = null;
    now.value = NowPlaying(station.name, 'بث مباشر', isLive: true);
    await player.setAudioSource(
      AudioSource.uri(
        Uri.parse(station.url),
        tag: MediaItem(
          id: 'live_${station.id}',
          title: station.name,
          artist: 'بث مباشر',
        ),
      ),
    );
    unawaited(player.play());
  }

  /// رقم الآية من ١ إلى ٦٢٣٦
  static int globalAyah(int surah, int ayah) {
    var n = 0;
    for (var s = 1; s < surah; s++) {
      n += QuranService.surah(s).verses.length;
    }
    return n + ayah;
  }

  /// يشغّل آيات من [from] إلى [to] بسورة [surah].
  /// [ayahRepeat] كم مرة تتكرر كل آية، و[rangeRepeat] كم مرة يتكرر المقطع
  /// كله (0 = بلا توقف). مفيد للحفظ.
  static Future<void> playAyahs(
    AyahReciter reciter,
    int surah,
    int from,
    int to, {
    int ayahRepeat = 1,
    int rangeRepeat = 1,
    bool saveData = false,
    String title = '',
  }) async {
    await init();
    _resetLong();
    final count = QuranService.surah(surah).verses.length;
    from = from.clamp(1, count);
    to = to.clamp(from, count);
    final sources = <AudioSource>[];
    final ayahs = <(int, int)?>[];
    final name = QuranService.surah(surah).name;
    AudioSource src(int global, String id, String t) {
      final tag = MediaItem(
        id: id,
        title: t,
        artist: reciter.nameAr,
        album: name,
      );
      // إذا الآية نازلة على الجهاز نسمعها منه (بلا نت)
      final local = AyahAudioStore.localFile(reciter.id, global);
      return local != null
          ? AudioSource.file(local.path, tag: tag)
          : AudioSource.uri(
              Uri.parse(reciter.url(global, saveData: saveData)),
              tag: tag,
            );
    }

    // البسملة قبل أول آية بالسورة (عدا الفاتحة لأنها آية منها، والتوبة)
    if (from == 1 && surah != 1 && surah != 9) {
      sources.add(src(1, 'b_$surah', 'بسم الله الرحمن الرحيم'));
      ayahs.add(null);
    }
    final base = globalAyah(surah, 0);
    final loops = rangeRepeat <= 0 ? 1 : rangeRepeat;
    for (var l = 0; l < loops; l++) {
      for (var a = from; a <= to; a++) {
        for (var r = 0; r < ayahRepeat.clamp(1, 20); r++) {
          sources.add(
            src(base + a, '${surah}_${a}_${l}_$r', 'سورة $name • $a'),
          );
          ayahs.add((surah, a));
        }
      }
    }
    _reciter = null;
    _queueSurahs = const [];
    _queueAyahs = ayahs;
    _snap = () {
      final at = playingAyah.value;
      final a = at != null && at.$1 == surah ? at.$2 : from;
      return () => playAyahs(
        reciter,
        surah,
        a,
        to,
        ayahRepeat: ayahRepeat,
        rangeRepeat: rangeRepeat,
        saveData: saveData,
        title: title,
      );
    };
    _tafsirUrl = null;
    now.value = NowPlaying(
      title.isEmpty ? 'سورة $name • $from${to > from ? '-$to' : ''}' : title,
      reciter.nameAr,
      surah: surah,
    );
    await player.setLoopMode(rangeRepeat <= 0 ? LoopMode.all : LoopMode.off);
    await player.setSpeed(1);
    await player.setAudioSources(sources, initialIndex: 0);
    _onIndex(0);
    unawaited(player.play());
  }

  /// يشغّل آيات من ([fromS]:[fromA]) إلى ([toS]:[toA]) حتى لو بأكثر من سورة
  /// (صفحة، جزء، أو المصحف كله). [ayahRepeat] كم مرة تتكرر كل آية
  /// (0 = الآية تتكرر بلا توقف لحد ما ينتقل بنفسه)، و[rangeRepeat] كم مرة
  /// يتكرر المقطع كله (0 = بلا توقف). [speed] سرعة التلاوة.
  static Future<void> playRange(
    AyahReciter reciter,
    int fromS,
    int fromA,
    int toS,
    int toA, {
    int ayahRepeat = 1,
    int rangeRepeat = 1,
    double speed = 1,
    bool saveData = false,
    bool resume = false,
  }) async {
    await init();
    _resetLong();
    final endS = toS, endA = toA;
    _snap = () {
      final at = playingAyah.value;
      return () => playRange(
        reciter,
        at?.$1 ?? fromS,
        at?.$2 ?? fromA,
        endS,
        endA,
        ayahRepeat: ayahRepeat,
        rangeRepeat: rangeRepeat,
        speed: speed,
        saveData: saveData,
        resume: resume,
      );
    };
    _tafsirUrl = null;
    // استماع طويل (أكثر من سورة، بدون تكرار): سورة سورة حتى يبدي بسرعة
    // وما يحمّل آلاف الملفات مرة وحدة، ويكمل وحده لحد الآخر
    final part = firstPart(fromS, toS, toA, ayahRepeat, rangeRepeat);
    if (part.$3) {
      _cont = _RangeCont(reciter, fromS + 1, toS, toA, speed, saveData, resume);
    }
    toS = part.$1;
    toA = part.$2;
    final cont = _cont;
    if (resume) _resumeAyahReciter = reciter.id;
    final list = rangeAyahs(fromS, fromA, toS, toA);
    if (list.isEmpty) return;
    final sources = <AudioSource>[];
    final ayahs = <(int, int)?>[];
    final items = <_QItem>[];
    AudioSource src(int global, String id, String t, String album) {
      final tag = MediaItem(
        id: id,
        title: t,
        artist: reciter.nameAr,
        album: album,
      );
      final local = AyahAudioStore.localFile(reciter.id, global);
      items.add(_QItem(global, tag, local != null));
      return local != null
          ? AudioSource.file(local.path, tag: tag)
          : AudioSource.uri(
              Uri.parse(reciter.url(global, saveData: saveData)),
              tag: tag,
            );
    }

    final reps = ayahRepeat <= 0 ? 1 : ayahRepeat.clamp(1, 20);
    final loops = rangeRepeat <= 0 ? 1 : rangeRepeat.clamp(1, 20);
    for (var l = 0; l < loops; l++) {
      for (final (su, a) in list) {
        final name = QuranService.surah(su).name;
        // البسملة قبل أول آية بالسورة (عدا الفاتحة لأنها آية منها، والتوبة)
        if (a == 1 && su != 1 && su != 9) {
          sources.add(src(1, 'b_${su}_$l', 'بسم الله الرحمن الرحيم', name));
          ayahs.add(null);
        }
        for (var r = 0; r < reps; r++) {
          sources.add(
            src(
              globalAyah(su, a),
              '${su}_${a}_${l}_$r',
              'سورة $name • $a',
              name,
            ),
          );
          ayahs.add((su, a));
        }
      }
    }
    _reciter = null;
    _queueSurahs = const [];
    _queueAyahs = ayahs;
    _cont = cont;
    final first = QuranService.surah(fromS).name;
    now.value = NowPlaying(
      fromS == toS
          ? 'سورة $first • $fromA${toA > fromA ? '-$toA' : ''}'
          : 'سورة $first $fromA - سورة ${QuranService.surah(toS).name} $toA',
      reciter.nameAr,
      surah: fromS,
    );
    await player.setLoopMode(
      ayahRepeat <= 0
          ? LoopMode.one
          : rangeRepeat <= 0
          ? LoopMode.all
          : LoopMode.off,
    );
    await player.setSpeed(speed.clamp(0.5, 2.0));
    final gen = ++_keepGen;
    await player.setAudioSources(sources, initialIndex: 0);
    _onIndex(0);
    unawaited(player.play());
    if (keepAyat && items.any((x) => !x.local)) {
      unawaited(_keepAhead(gen, reciter, items, saveData));
    }
  }

  /// الآيات تنحفظ بالتلفون وهي تشتغل (يطفيها من الإعدادات)
  static bool keepAyat = true;
  static int _keepGen = 0;

  /// كم آية قدّام اللي شغّالة ننزّلها مقدماً
  static const keepWindow = 12;

  /// وقت الاستماع من النت: ينزّل الآيات الجاية للتلفون وحدة وحدة قبل ما
  /// يوصلها، ويبدّلها بالقائمة بنسخة الجهاز. هيچ ما يوقف يحمّل بين آية
  /// وآية، والمرة الجاية كلها من الجهاز (بدون نت). يوقف إذا تبدّل التشغيل.
  static Future<void> _keepAhead(
    int gen,
    AyahReciter reciter,
    List<_QItem> items,
    bool saveData,
  ) async {
    final client = AyahAudioStore.newClient();
    final failed = <int>{};
    var saved = 0;
    try {
      while (gen == _keepGen) {
        final cur = player.currentIndex ?? 0;
        int? j;
        for (var k = cur; k < items.length && k <= cur + keepWindow; k++) {
          final it = items[k];
          if (!it.local && !failed.contains(it.global)) {
            j = k;
            break;
          }
        }
        if (j == null) {
          if (items.every((x) => x.local || failed.contains(x.global))) break;
          await Future<void>.delayed(const Duration(seconds: 1));
          continue;
        }
        final g = items[j].global;
        final ok = await AyahAudioStore.saveOne(
          client,
          reciter,
          g,
          saveData: saveData,
        );
        if (gen != _keepGen) break;
        if (!ok) {
          failed.add(g);
          continue;
        }
        saved++;
        final f = AyahAudioStore.localFile(reciter.id, g);
        // نفس الآية ممكن تتكرر بالقائمة (التكرار): كل مكان بعد الشغّالة
        for (var k = 0; k < items.length; k++) {
          final it = items[k];
          if (it.global != g || it.local) continue;
          // نبدّل بس اللي بعد الجاية، حتى ما نمس الشغّالة ولا اللي ديتحمّل
          // هسه (هي تكمل من النت، والباقي من الجهاز)
          if (f == null || k < (player.currentIndex ?? 0) + 2) {
            it.local = true;
            continue;
          }
          try {
            await player.removeAudioSourceAt(k);
            await player.insertAudioSource(
              k,
              AudioSource.file(f.path, tag: it.tag),
            );
            it.local = true;
          } catch (_) {
            it.local = true;
          }
          if (gen != _keepGen) break;
        }
      }
    } finally {
      client.close();
      if (saved > 0) AyahAudioStore.changed.value++;
    }
  }

  /// الجزء الأول من استماع طويل: (لحد السورة، لحد الآية، يكمل بعده؟).
  /// أكثر من سورة وبدون تكرار = السورة الأولى بس، والباقي يكمل وحده.
  @visibleForTesting
  static (int, int, bool) firstPart(
    int fromS,
    int toS,
    int toA,
    int ayahRepeat,
    int rangeRepeat,
  ) {
    if (toS > fromS && ayahRepeat == 1 && rangeRepeat == 1) {
      return (fromS, QuranService.surah(fromS).verses.length, true);
    }
    return (toS, toA, false);
  }

  /// كل الآيات من ([fromS]:[fromA]) إلى ([toS]:[toA]) بالترتيب
  static List<(int, int)> rangeAyahs(int fromS, int fromA, int toS, int toA) {
    fromS = fromS.clamp(1, 114);
    toS = toS.clamp(fromS, 114);
    final out = <(int, int)>[];
    for (var su = fromS; su <= toS; su++) {
      final n = QuranService.surah(su).verses.length;
      final a0 = su == fromS ? fromA.clamp(1, n) : 1;
      final a1 = su == toS ? toA.clamp(1, n) : n;
      for (var a = a0; a <= a1; a++) {
        out.add((su, a));
      }
    }
    return out;
  }

  /// يشغّل مقطع قصير مرة وحدة من ملفات التطبيق (مثل تسجيل دعاء)
  /// [asset]: ملف داخل التطبيق، أو مسار ملف بالجهاز (يبدي بـ /)، أو رابط http
  static Future<void> playClip(String asset, String title) async {
    await init();
    _resetLong();
    _snap = null;
    _reciter = null;
    _queueSurahs = const [];
    _queueAyahs = const [];
    playingAyah.value = null;
    now.value = null;
    await player.setLoopMode(LoopMode.off);
    await player.setSpeed(1);
    final source = asset.startsWith('http')
        ? AudioSource.uri(
            Uri.parse(asset),
            tag: MediaItem(id: 'clip_$asset', title: title, artist: 'الجودي'),
          )
        : asset.startsWith('/')
        ? AudioSource.file(
            asset,
            tag: MediaItem(id: 'clip_$asset', title: title, artist: 'الجودي'),
          )
        : AudioSource.asset(
            asset,
            tag: MediaItem(id: 'clip_$asset', title: title, artist: 'الجودي'),
          );
    await player.setAudioSource(source);
    unawaited(player.play());
  }

  /// يسمّع ملف صوت من النت مرة وحدة (مثلاً تجربة أذان قبل تنزيله).
  /// [subtitle] إذا انطى، يطلع بالمشغّل الصغير ويوكّفه منه (مثل التفسير)
  /// قسم التفسير: أي سورة وأي تفسير شغّال هسه، حتى «كمّل» يرجع له
  static (int surah, int tafsirId, String url)? _tafsirSec;
  static DateTime _lastTafsirSave = DateTime(2000);

  /// يشغّل تفسير سورة من قسم التفسير ويحفظ وين وصل (من [at])
  static Future<void> playTafsirSection(
    String url,
    String title, {
    required int surah,
    required int tafsirId,
    String? subtitle,
    Duration at = Duration.zero,
  }) async {
    await playUrl(url, title, subtitle: subtitle);
    _tafsirSec = (surah, tafsirId, url);
    _saveTafsirSpot(Duration.zero, force: true);
    if (at > Duration.zero) await player.seek(at);
  }

  static void _saveTafsirSpot(Duration p, {bool force = false}) {
    final t = _tafsirSec;
    if (t == null || playingUrl.value != t.$3) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastTafsirSave).inSeconds < 10) return;
    _lastTafsirSave = now;
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          '${lastKey}_tafsir',
          jsonEncode({
            'type': 'tafsir',
            's': t.$1,
            't': t.$2,
            'ms': p.inMilliseconds,
          }),
        );
      } catch (_) {}
    }());
  }

  static Future<void> playUrl(
    String url,
    String title, {
    String? subtitle,
  }) async {
    await init();
    _resetLong();
    _reciter = null;
    _queueSurahs = const [];
    _queueAyahs = const [];
    playingAyah.value = null;
    now.value = subtitle == null ? null : NowPlaying(title, subtitle);
    playingUrl.value = url;
    await player.setLoopMode(LoopMode.off);
    await player.setSpeed(1);
    await player.setAudioSource(
      AudioSource.uri(
        Uri.parse(url),
        tag: MediaItem(id: 'url_$url', title: title, artist: 'الجودي'),
      ),
    );
    unawaited(player.play());
  }

  /// يشغّل التفسير الصوتي، ويحفظ وين وصلت التلاوة حتى ترجع من نفس الآية
  /// (أو نفس الثانية بالسورة الكاملة) لما يخلص التفسير أو يوكّفه.
  static Future<void> playTafsir(
    String url,
    String title, {
    String? subtitle,
  }) async {
    final back = captureForTafsir();
    await playUrl(url, title, subtitle: subtitle);
    _tafsirUrl = url;
    _afterTafsir = back;
  }

  /// وين وصلت التلاوة هسه (null إذا ماكو تلاوة: إذاعة، مقطع، أو ولا شي)
  static Future<void> Function()? captureForTafsir() {
    final hadRecitation = now.value != null && playingUrl.value == null;
    return hadRecitation ? _snap?.call() : null;
  }

  @visibleForTesting
  static set debugSnap(Future<void> Function() Function()? f) => _snap = f;

  /// يوكّف التفسير الصوتي ويرجّع التلاوة من نفس مكانها (إذا كانت شغالة قبله)
  static Future<void> endTafsir() async {
    final back = _afterTafsir;
    _afterTafsir = null;
    _tafsirUrl = null;
    if (back == null) {
      await stop();
      return;
    }
    try {
      await back();
    } catch (_) {
      await stop();
    }
  }

  /// للفحص: هل اكو تلاوة تنتظر ترجع بعد التفسير؟
  @visibleForTesting
  static bool get debugWillResumeAfterTafsir => _afterTafsir != null;

  static Future<void> toggle() async {
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  static Future<void> stop() async {
    _resetLong();
    _afterTafsir = null;
    _tafsirUrl = null;
    await player.stop();
    await player.setLoopMode(LoopMode.off);
    await player.setSpeed(1);
    now.value = null;
    playingAyah.value = null;
    _queueAyahs = const [];
  }

  /// أوامر مربع الاستماع اللي بشاشة القفل (state، toggle، next، previous).
  /// state يرجّع null إذا ماكو شي محمّل بالمشغّل.
  static Future<Object?> handleLockMedia(MethodCall call) async {
    // مربع شاشة القفل يشغّل ويتحكم بـ«صوت فقط» بس، مو باقي الأقسام
    // (أحمد ٢٥ ك١: «تشغيل الصوت لي بفقل الشاشة فقط من قسم صوت فقط»)
    final n = audioOnlyOn ? now.value : null;
    switch (call.method) {
      case 'resume':
        return resumeAudioOnly();
      case 'state':
        if (n == null) return null;
        return {
          'title': n.title,
          'subtitle': n.subtitle,
          'playing': player.playing,
          'live': n.isLive,
          'hasNext': player.hasNext,
          'hasPrevious': player.hasPrevious,
        };
      case 'toggle':
        if (n == null) return false;
        await toggle();
        return player.playing;
      case 'next':
        if (n == null || !player.hasNext) return false;
        await next();
        return true;
      case 'previous':
        if (n == null || !player.hasPrevious) return false;
        await previous();
        return true;
    }
    return null;
  }

  static Future<void> next() => player.seekToNext();
  static Future<void> previous() => player.seekToPrevious();

  static Future<void> dispose() async {
    await _posSub?.cancel();
    await _indexSub?.cancel();
    await player.dispose();
  }
}

/// باقي الاستماع الطويل (السور اللي بعد السورة الحالية)
class _RangeCont {
  const _RangeCont(
    this.reciter,
    this.fromS,
    this.toS,
    this.toA,
    this.speed,
    this.saveData,
    this.resume,
  );
  final AyahReciter reciter;
  final int fromS;
  final int toS;
  final int toA;
  final double speed;
  final bool saveData;
  final bool resume;
}

/// آية بقائمة التشغيل: رقمها العام، وصفها، وإذا صارت من الجهاز
class _QItem {
  _QItem(this.global, this.tag, this.local);
  final int global;
  final MediaItem tag;
  bool local;
}
