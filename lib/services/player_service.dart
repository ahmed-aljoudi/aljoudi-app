import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../data/ayah_reciters.dart';
import 'audio_downloads.dart';
import 'ayah_audio_store.dart';
import 'media_api.dart';
import 'quran_service.dart';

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
  static List<(int, int)?> _queueAyahs = const [];
  static void Function(int surah, int ayah)? onAyahHeard;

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
      player.processingStateStream.listen((st) {
        // خلصت التلاوة: الشريط يختفي وحده
        if (st == ProcessingState.completed) {
          playingAyah.value = null;
          now.value = null;
        }
      });
      _ready = true;
    } catch (e) {
      debugPrint('player init: $e');
      _initing = null;
    }
  }

  static void _onIndex(int? i) {
    if (_queueAyahs.isNotEmpty) {
      final a = (i != null && i < _queueAyahs.length) ? _queueAyahs[i] : null;
      playingAyah.value = a;
      if (a != null) onAyahHeard?.call(a.$1, a.$2);
      return;
    }
    final r = _reciter;
    if (i == null || r == null || i >= _queueSurahs.length) return;
    final surah = _queueSurahs[i];
    now.value = NowPlaying(
      'سورة ${QuranService.surah(surah).name}',
      r.name,
      reciterId: r.id,
      surah: surah,
    );
  }

  /// يشغّل سورة، ويكمل بالسور اللي بعدها تلقائياً
  static Future<void> playSurah(
    Reciter reciter,
    Moshaf moshaf,
    int surah,
  ) async {
    await init();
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
    await player.setLoopMode(LoopMode.off);
    await player.setSpeed(1);
    await player.setAudioSources(sources, initialIndex: start);
    unawaited(player.play());
  }

  /// يشغّل بث مباشر (إذاعة)
  static Future<void> playLive(LiveStation station) async {
    await init();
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
  }) async {
    await init();
    final list = rangeAyahs(fromS, fromA, toS, toA);
    if (list.isEmpty) return;
    final sources = <AudioSource>[];
    final ayahs = <(int, int)?>[];
    AudioSource src(int global, String id, String t, String album) {
      final tag = MediaItem(
        id: id,
        title: t,
        artist: reciter.nameAr,
        album: album,
      );
      final local = AyahAudioStore.localFile(reciter.id, global);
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
    await player.setAudioSources(sources, initialIndex: 0);
    _onIndex(0);
    unawaited(player.play());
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
  static Future<void> playClip(String asset, String title) async {
    await init();
    _reciter = null;
    _queueSurahs = const [];
    _queueAyahs = const [];
    playingAyah.value = null;
    now.value = null;
    await player.setLoopMode(LoopMode.off);
    await player.setSpeed(1);
    await player.setAudioSource(
      AudioSource.asset(
        asset,
        tag: MediaItem(id: 'clip_$asset', title: title, artist: 'الجودي'),
      ),
    );
    unawaited(player.play());
  }

  /// يسمّع ملف صوت من النت مرة وحدة (مثلاً تجربة أذان قبل تنزيله)
  static Future<void> playUrl(String url, String title) async {
    await init();
    _reciter = null;
    _queueSurahs = const [];
    _queueAyahs = const [];
    playingAyah.value = null;
    now.value = null;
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

  static Future<void> toggle() async {
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  static Future<void> stop() async {
    await player.stop();
    await player.setLoopMode(LoopMode.off);
    await player.setSpeed(1);
    now.value = null;
    playingAyah.value = null;
    _queueAyahs = const [];
  }

  static Future<void> next() => player.seekToNext();
  static Future<void> previous() => player.seekToPrevious();

  static Future<void> dispose() async {
    await _indexSub?.cancel();
    await player.dispose();
  }
}
