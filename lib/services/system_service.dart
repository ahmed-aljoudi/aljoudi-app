import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// أشياء بسيطة من نظام أندرويد: نوع الجهاز وإعدادات البطارية.
class SystemService {
  SystemService._();
  static const _channel = MethodChannel('aljoodi/system');

  /// للمعاينات والاختبارات فقط
  @visibleForTesting
  static bool? debugAndroid;

  static bool get android =>
      debugAndroid ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  /// نوع الجهاز بأحرف صغيرة (xiaomi, samsung, huawei ...)
  static Future<String> manufacturer() async {
    if (!android) return '';
    try {
      return (await _channel.invokeMethod<String>('manufacturer') ?? '')
          .toLowerCase();
    } catch (_) {
      return '';
    }
  }

  /// null = ما نعرف
  static Future<bool?> batteryUnrestricted() async {
    if (!android) return null;
    try {
      return await _channel.invokeMethod<bool>('batteryUnrestricted');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openBatterySettings() => _call('openBatterySettings');
  static Future<bool> openAutostart() => _call('openAutostart');

  /// يرسم إشعار المسبحة بقفل الشاشة من جديد (أو يشيله إذا مطفي)
  static Future<bool> tasbeehLock() => _call('tasbeehLock');

  static Future<bool> _call(String m) async {
    if (!android) return false;
    try {
      return await _channel.invokeMethod<bool>(m) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// مفتاح خطوات البطارية الخاصة بنوع الجهاز (بالترجمات: rel_brand_xxx)
  static String brandKey(String maker) {
    if (maker.contains('xiaomi') ||
        maker.contains('redmi') ||
        maker.contains('poco')) {
      return 'xiaomi';
    }
    if (maker.contains('samsung')) return 'samsung';
    if (maker.contains('huawei') || maker.contains('honor')) return 'huawei';
    if (maker.contains('oppo') ||
        maker.contains('realme') ||
        maker.contains('oneplus')) {
      return 'oppo';
    }
    if (maker.contains('vivo') || maker.contains('iqoo')) return 'vivo';
    return 'other';
  }

  /// الأجهزة اللي بيها صفحة "تشغيل تلقائي" خاصة
  static bool hasAutostart(String brand) =>
      const ['xiaomi', 'huawei', 'oppo', 'vivo'].contains(brand);

  // ---------- دعاء الركوب بالسيارة ----------

  /// هل عندنا إذن "الأجهزة القريبة"؟
  static Future<bool> carAllowed() => _call('carAllowed');

  /// يطلب الإذن (يرجّع true إذا انسمح)
  static Future<bool> carRequest() => _call('carRequest');

  /// يطلع إشعار دعاء الركوب هسه للتجربة
  static Future<bool> carTest() => _call('carTest');

  /// أجهزة البلوتوث المقترنة: name, address, car
  static Future<List<Map<String, Object?>>> carPaired() async {
    if (!android) return const [];
    try {
      final r = await _channel.invokeMethod<List<Object?>>('carPaired') ?? [];
      return [
        for (final e in r)
          if (e is Map) Map<String, Object?>.from(e),
      ];
    } catch (_) {
      return const [];
    }
  }

  // ---------- الصامت التلقائي وقت الصلاة ----------

  /// يحفظ أوقات الصامت [start, end, start, end ...] بالملّي ثانية،
  /// والموبايل نفسه يبدّل الوضع ويرجّعه حتى لو التطبيق مسكّر.
  /// منبّه خفيف يعبّي جدول الأذان بالخلفية كل يوم تقريباً (حتى لو ما انفتح التطبيق)
  static Future<void> scheduleRefresh() async {
    if (!android) return;
    try {
      await _channel.invokeMethod('scheduleRefresh');
    } catch (_) {}
  }

  static Future<void> setSilentWindows(List<int> flat, String mode) async {
    if (!android) return;
    try {
      await _channel.invokeMethod('setSilentWindows', {
        'windows': flat,
        'mode': mode,
      });
    } catch (_) {}
  }

  /// أوقات الأذان اللي يشغّلها التطبيق نفسه (حتى الأزرار الجانبية توقفه).
  /// قائمة فارغة تمسح المجدول.
  static Future<void> setAdhanAlarms(List<Map<String, Object?>> alarms) async {
    if (!android) return;
    try {
      await _channel.invokeMethod('setAdhanAlarms', {'alarms': alarms});
    } catch (_) {}
  }

  /// هل التطبيق جاب «إذن التنبيهات الدقيقة» (لازم للأذان من التطبيق)
  static Future<bool> exactAlarms() => _call('exactAlarms');

  /// الموبايل على واي فاي (حتى نقترح تنزيل النموذج الأدق بدون ما ياكل الباقة)
  static Future<bool> onWifi() => _call('onWifi');

  /// هل التطبيق عنده إذن "عدم الإزعاج" (يحتاجه الصامت التام)
  static Future<bool> dndAccess() => _call('dndAccess');
  static Future<bool> openDndSettings() => _call('openDndSettings');

  // ---------- أذان من ملف بموبايل المستخدم ----------

  /// يفتح اختيار ملف صوت (أو أكثر من ملف مرة وحدة)، ويحفظها بمجلد المنبّهات بالموبايل.
  /// [fade]: يخلي أول ٨ ثواني تبدي هادئة وتعلى تدريجي.
  /// يرجّع قائمة (uri, name, low, title, artist)، أو null إذا لغى،
  /// أو يرمي 'old_android' / 'failed'. [failed]: عدد الملفات اللي ما انضافت.
  /// [low]: جودة الملف واطية (صوته ممكن يطلع مو واضح).
  /// [title] و[artist]: المكتوب داخل الملف (نطلع منه اسم المؤذن).
  static Future<
    ({
      List<({String uri, String name, bool low, String title, String artist})>
      items,
      int failed,
    })?
  >
  importAdhan({required bool fade}) async {
    if (!android) throw 'unsupported';
    final r = await _channel.invokeMethod<Map>('importAdhan', {'fade': fade});
    if (r == null) return null;
    final list = (r['items'] as List?) ?? [r];
    return (
      items: [
        for (final m in list.cast<Map>())
          (
            uri: m['uri'] as String,
            name: m['name'] as String,
            low: m['low'] == true,
            title: (m['title'] as String?) ?? '',
            artist: (m['artist'] as String?) ?? '',
          ),
      ],
      failed: (r['failed'] as int?) ?? 0,
    );
  }

  /// أذان نزّلناه داخل التطبيق: نجهّزه حتى يشتغل بالإشعار
  static Future<String> importAdhanFile({
    required String path,
    required String name,
    required bool fade,
  }) async {
    if (!android) throw 'unsupported';
    final r = await _channel.invokeMethod<Map>('importAdhanFile', {
      'path': path,
      'name': name,
      'fade': fade,
    });
    return r!['uri'] as String;
  }

  /// «الله أكبر الله أكبر» بس، مقصوصة من الأذان الهادئ اللي داخل التطبيق.
  /// ترجع رابط الصوت، أو null إذا ما صار.
  static Future<String?> makeTakbeer() async {
    if (!android) return null;
    try {
      return await _channel.invokeMethod<String>('makeTakbeer');
    } catch (_) {
      return null;
    }
  }

  static Future<void> deleteSound(String uri) async {
    if (!android) return;
    try {
      await _channel.invokeMethod('deleteSound', {'uri': uri});
    } catch (_) {}
  }

  // ---------- «اسمعه»: الصوت نفسه بمشغّل التطبيق ----------

  /// الصوت اللي دا يشتغل هسه بزر «اسمعه» (null = ماكو شي شغّال)
  static final ValueNotifier<String?> previewing = ValueNotifier(null);
  static Timer? _previewWatch;

  /// يشغّل الأذان أو النغمة بنفس مشغّل الأذان (مو إشعار تجربة).
  /// ضغطة ثانية على نفس الصوت توقفه. يرجّع false إذا ما كدر يشغّله.
  static Future<bool> previewSound({
    required String id,
    String? uri,
    String? file,
    bool loud = false,
  }) async {
    if (!android || (uri == null && file == null)) return false;
    final was = previewing.value;
    try {
      final ok = await _channel.invokeMethod<bool>('previewSound', {
        'uri': uri ?? '',
        'file': file ?? '',
        'loud': loud,
      });
      if (ok != true) {
        previewing.value = null;
        return false;
      }
      previewing.value = was == id ? null : id;
      _previewWatch?.cancel();
      if (previewing.value != null) {
        _previewWatch = Timer.periodic(const Duration(seconds: 1), (t) async {
          bool on;
          try {
            on = await _channel.invokeMethod<bool>('previewPlaying') ?? false;
          } catch (_) {
            on = false;
          }
          if (!on) {
            t.cancel();
            previewing.value = null;
          }
        });
      }
      return true;
    } catch (_) {
      previewing.value = null;
      return false;
    }
  }

  /// يوقف «اسمعه» (لما يختار صوت أو يطلع من الصفحة)
  static Future<void> stopPreview() async {
    _previewWatch?.cancel();
    if (previewing.value == null) return;
    previewing.value = null;
    if (!android) return;
    try {
      await _channel.invokeMethod('stopPreview');
    } catch (_) {}
  }
}
