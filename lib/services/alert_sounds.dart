import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../config/media_config.dart';

/// صوت تنبيه يختاره المستخدم (لكل صلاة، وللأذكار والاستغفار)
class AlertSound {
  /// default = صوت الجهاز، silent = بدون صوت، والباقي اسم ملف الصوت
  final String id;
  final String nameAr;
  final String nameEn;

  /// اسم الملف بدون امتداد (بالأندرويد: res/raw، وبالتطبيق: assets/sounds)
  final String? file;

  /// صوت اختاره المستخدم من ملف بموبايله (أندرويد): عنوانه بالموبايل
  final String? uri;
  const AlertSound(this.id, this.nameAr, this.nameEn, this.file, {this.uri});

  bool get isCustom => uri != null;

  bool get isSilent => id == 'silent';

  /// بدون صوت: "بدون صوت" و"اهتزاز فقط"
  bool get noSound => id == 'silent' || id == 'vibrate';
}

class AlertSounds {
  AlertSounds._();

  /// النغمات الهادئة (مصنوعة خصيصاً للجودي، بدون أي حقوق لأحد)
  static const List<AlertSound> tones = [
    AlertSound('tone_soft', 'نغمة هادئة', 'Soft chime', 'tone_soft'),
    AlertSound('tone_bell', 'نغمة جرس', 'Bell', 'tone_bell'),
    AlertSound('tone_short', 'نغمة قصيرة', 'Short tone', 'tone_short'),
    AlertSound('tone_harp', 'نغمة قيثارة', 'Harp', 'tone_harp'),
    AlertSound(
      'tone_dawn',
      'نغمة الفجر (تبدي هادئة)',
      'Dawn (gentle start)',
      'tone_dawn',
    ),
    AlertSound('tone_drops', 'نغمة قطرات', 'Drops', 'tone_drops'),
    AlertSound('tone_chimes', 'نغمة أجراس الريح', 'Wind chimes', 'tone_chimes'),
    AlertSound('tone_nay', 'نغمة ناي', 'Nay flute', 'tone_nay'),
  ];

  static const AlertSound deviceDefault = AlertSound(
    'default',
    'صوت تنبيه الجهاز',
    'Device sound',
    null,
  );
  static const AlertSound vibrate = AlertSound(
    'vibrate',
    'اهتزاز فقط',
    'Vibrate only',
    null,
  );
  static const AlertSound silent = AlertSound(
    'silent',
    'بدون صوت (إشعار فقط)',
    'Silent',
    null,
  );

  /// أصوات المؤذنين من ملف الإعدادات (إذا أضفنا تسجيلات)
  static List<AlertSound> get adhanVoices => [
    for (final v in MediaConfig.adhanVoices)
      if (v.file != null)
        AlertSound(
          'adhan_${v.id}',
          'أذان: ${v.nameAr}',
          'Adhan: ${v.nameEn}',
          v.file,
        ),
  ];

  /// أصوات المستخدم نفسه (أذان من ملف بموبايله)، تنملي من الإعدادات
  static List<AlertSound> custom = [];

  static List<AlertSound> get all => [
    deviceDefault,
    ...custom,
    ...adhanVoices,
    ...tones,
    vibrate,
    silent,
  ];

  static AlertSound byId(String id) =>
      all.firstWhere((s) => s.id == id, orElse: () => deviceDefault);

  /// بالآيفون: أصوات التنبيه لازم تكون بمجلد Library/Sounds
  /// فننسخها من داخل التطبيق أول مرة.
  static Future<void> prepareIosSounds() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      final lib = await getLibraryDirectory();
      final dir = Directory('${lib.path}/Sounds');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      for (final s in all) {
        // الأذان الطويل ما يصير تنبيه بالآيفون (حده ٣٠ ثانية)
        if (s.file == null || s.id.startsWith('adhan_')) continue;
        final out = File('${dir.path}/${s.file}.wav');
        if (out.existsSync()) continue;
        final data = await rootBundle.load('assets/sounds/${s.file}.wav');
        await out.writeAsBytes(data.buffer.asUint8List());
      }
    } catch (e) {
      debugPrint('ios sounds: $e');
    }
  }
}
