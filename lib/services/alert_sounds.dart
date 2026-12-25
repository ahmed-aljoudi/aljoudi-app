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

  /// أذان فجر (بيه «الصلاة خير من النوم»): يطلع بس بقائمة الفجر
  final bool fajrOnly;
  const AlertSound(
    this.id,
    this.nameAr,
    this.nameEn,
    this.file, {
    this.uri,
    this.fajrOnly = false,
  });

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
      'نغمة الفجر (تبدأ هادئة)',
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

  /// أذانات داخل التطبيق ما لكيناها بالجهاز (إذا ما نزلت وقت البناء).
  /// نخفيها حتى التنبيه يرجع لصوت الجهاز بدل ما يطلع ساكت.
  static Set<String> missingBuiltIn = {};

  /// نتأكد إن ملفات الأذان اللي داخل التطبيق موجودة فعلاً
  static Future<void> checkBuiltIn() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    const ch = MethodChannel('aljoodi/system');
    final missing = <String>{};
    for (final v in MediaConfig.adhanVoices) {
      if (v.file == null) continue;
      try {
        final ok = await ch.invokeMethod<bool>('hasRaw', {'name': v.file});
        if (ok == false) missing.add(v.file!);
      } catch (_) {
        // ما نعرف: نخليه مثل ما هو
      }
    }
    missingBuiltIn = missing;
  }

  /// أصوات المؤذنين من ملف الإعدادات (إذا أضفنا تسجيلات)
  static List<AlertSound> get adhanVoices => [
    for (final v in MediaConfig.adhanVoices)
      if (v.file != null && !missingBuiltIn.contains(v.file))
        AlertSound(
          'adhan_${v.id}',
          'أذان: ${v.nameAr}',
          'Adhan: ${v.nameEn}',
          v.file,
          fajrOnly: isFajrText(v.id),
        ),
  ];

  /// النص يدل على أذان الفجر؟
  static bool isFajrText(String s) {
    final t = s.toLowerCase();
    return t.contains('فجر') || t.contains('fajr') || t.contains('subuh');
  }

  /// اسم واضح للصوت من المكتوب داخل الملف:
  /// "أذان الفجر -بصوت محمد ناجى" ← "محمد ناجى"، وإذا ماكو "بصوت" ناخذ المؤدي
  /// (إذا مو اسم موقع)، وإلا العنوان، وإلا اسم الملف.
  /// [fajr]: إذا العنوان أو اسم الملف يدل على أذان الفجر.
  static ({String name, bool fajr}) nameFromTags({
    String title = '',
    String artist = '',
    required String fileName,
  }) {
    String clean(String s) => s
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[\s\-.,،:_]+|[\s\-.,،:_]+$'), '')
        .trim();
    bool usable(String s) {
      if (s.isEmpty) return false;
      if (s.contains('\uFFFD')) return false; // ترميز مخربط
      final low = s.toLowerCase();
      if (low.contains('www') || low.contains('.net') || low.contains('.com')) {
        return false; // اسم موقع مو مؤذن
      }
      // حروف لاتينية غريبة (Ã ¿ Ç...) تعني عربي مقروء بترميز غلط
      final odd = RegExp(r'[\u00C0-\u00FF]').allMatches(s).length;
      return odd * 3 < s.length;
    }

    final t = clean(title);
    final a = clean(artist);
    final f = clean(fileName.replaceAll('_', ' '));
    String? name;
    final m = RegExp(r'بصوت\s*(.+)$').firstMatch(t);
    if (m != null && usable(clean(m.group(1)!))) name = clean(m.group(1)!);
    name ??= usable(a) ? a : null;
    name ??= usable(t) ? t : null;
    name ??= f.isEmpty ? 'adhan' : f;
    if (name.length > 40) name = name.substring(0, 40).trim();
    final fajr =
        (usable(t) && isFajrText(t)) || isFajrText(f) || isFajrText(name);
    return (name: name, fajr: fajr);
  }

  /// أصوات المستخدم نفسه (أذان من ملف بموبايله)، تنملي من الإعدادات
  static List<AlertSound> custom = [];

  /// أصوات داخل التطبيق اللي مسحها من القائمة (ما تطلع بأي مكان)
  /// (أحمد ٢٥ ك١: «خاصية مسح صوت او نغمه بكل التطبيق»، «مسح يختفي»)
  static Set<String> hidden = {};

  /// الأصوات اللي داخل التطبيق ويكدر يمسحها (الأذانات والنغمات)
  static List<AlertSound> get builtInDeletable => [...adhanVoices, ...tones];

  static List<AlertSound> get all => [
    deviceDefault,
    ...custom,
    for (final x in builtInDeletable)
      if (!hidden.contains(x.id)) x,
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
