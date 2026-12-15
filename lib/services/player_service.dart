import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'audio_downloads.dart';
import 'media_api.dart';
import 'quran_service.dart';

/// اللي شغّال هسه (يظهر بشريط التشغيل الصغير تحت)
class NowPlaying {
  final String title;
  final String subtitle;
  final bool isLive;
  final int? reciterId;
  final int? surah;
  const NowPlaying(this.title, this.subtitle,
      {this.isLive = false, this.reciterId, this.surah});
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

  static Future<void> init() async {
    if (_ready || kIsWeb) return;
    try {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'com.aljoodi.app.audio',
        androidNotificationChannelName: 'التلاوات',
        androidNotificationOngoing: true,
      );
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
      _indexSub = player.currentIndexStream.listen(_onIndex);
      _ready = true;
    } catch (e) {
      debugPrint('player init: $e');
    }
  }

  static void _onIndex(int? i) {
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
  static Future<void> playSurah(Reciter reciter, Moshaf moshaf, int surah) async {
    await init();
    final list = moshaf.surahs.toList()..sort();
    final start = list.indexOf(surah);
    if (start < 0) throw StateError('surah not available');
    _reciter = reciter;
    _queueSurahs = list;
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
    await player.setAudioSources(sources, initialIndex: start);
    unawaited(player.play());
  }

  /// يشغّل بث مباشر (إذاعة)
  static Future<void> playLive(LiveStation station) async {
    await init();
    _reciter = null;
    _queueSurahs = const [];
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

  static Future<void> toggle() async {
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  static Future<void> stop() async {
    await player.stop();
    now.value = null;
  }

  static Future<void> next() => player.seekToNext();
  static Future<void> previous() => player.seekToPrevious();

  static Future<void> dispose() async {
    await _indexSub?.cancel();
    await player.dispose();
  }
}
