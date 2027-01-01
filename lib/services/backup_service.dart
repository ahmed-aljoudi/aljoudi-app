import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'journal_file.dart';

/// نسخة احتياطية من إعدادات المستخدم وسجلاته (ملف JSON يحفظه وين ما يريد).
/// كلها على جهازه: ما ترتفع لأي سيرفر، ولا تحتاج حساب.
class BackupService {
  BackupService._();

  static const String appId = 'aljoodi';
  static const int version = 1;

  /// أشياء تخص هذا الجهاز بس (مسارات ملفات وحالات تنزيل)، ما تنقل لجهاز ثاني
  static const Set<String> deviceOnly = {
    'customSounds',
    'dhikrRecordings',
    'userBgPath',
    'tarteelModel',
    'updateCheckedAt',
    'reliabilityNudgeAfter',
    // يحتاج إذن «الظهور فوق التطبيقات» بنفس الموبايل
    'lockScreenOn',
    // عرض التنزيل (المصحف المطبوع ونموذج الترتيل) ينعرض من جديد بالموبايل
    // الجديد، لأن الملفات المنزّلة ما تنتقل ويا النسخة
    'printedOffered',
    'tarteelBaseOffered',
    'tarteelLiveOffered',
  };

  static bool _keep(String k) => !deviceOnly.contains(k);

  /// «مذكراتي» تدخل بالنسخة بس إذا شغّل «احفظها مع النسخة الاحتياطية»
  static bool _keepFor(SharedPreferences p, String k) =>
      _keep(k) && (k != 'journal' || p.getBool('journalInBackup') == true);

  /// كل البيانات القابلة للنقل، مع نوع كل قيمة حتى ترجع مثل ما هي
  static Map<String, dynamic> export(SharedPreferences p, {DateTime? now}) {
    final data = <String, dynamic>{};
    final keys = p.getKeys().where((k) => _keepFor(p, k)).toList()..sort();
    for (final k in keys) {
      final v = p.get(k);
      if (v is bool) {
        data[k] = {'t': 'b', 'v': v};
      } else if (v is int) {
        data[k] = {'t': 'i', 'v': v};
      } else if (v is double) {
        data[k] = {'t': 'd', 'v': v};
      } else if (v is String) {
        data[k] = {'t': 's', 'v': v};
      } else if (v is List) {
        data[k] = {'t': 'l', 'v': v.map((e) => '$e').toList()};
      }
    }
    // «مذكراتي» صارت بملف لحالها: تدخل بس إذا اختار
    if (JournalFile.ready && p.getBool('journalInBackup') == true) {
      final j = JournalFile.read();
      if (j != null) data['journal'] = {'t': 's', 'v': j};
    }
    return {
      'app': appId,
      'v': version,
      'at': (now ?? DateTime.now()).toIso8601String(),
      'data': data,
    };
  }

  static String encode(SharedPreferences p, {DateTime? now}) =>
      const JsonEncoder.withIndent(' ').convert(export(p, now: now));

  /// يتأكد إن الملف نسخة من الجودي. يرجّع البيانات أو null إذا مو صالح.
  static Map<String, dynamic>? parse(String text) {
    try {
      final m = jsonDecode(text);
      if (m is! Map || m['app'] != appId || m['data'] is! Map) return null;
      final v = m['v'];
      if (v is! int || v > version) return null;
      return Map<String, dynamic>.from(m['data'] as Map);
    } catch (_) {
      return null;
    }
  }

  /// يرجّع البيانات: يشيل الموجود (عدا أشياء الجهاز) ويكتب اللي بالملف.
  /// يرجّع عدد القيم اللي رجعت، أو -1 إذا الملف مو صالح (وما يتغير شي).
  /// [check] ينفّذ بعد الكتابة (يقرا الإعدادات من جديد)؛ إذا فشل نرجّع
  /// البيانات القديمة مثل ما كانت.
  static Future<int> restore(
    SharedPreferences p,
    String text, {
    void Function()? check,
  }) async {
    final old = jsonEncode(export(p));
    final oldJournal = JournalFile.read();
    final n = await _write(p, text);
    if (n < 0 || check == null) return n;
    try {
      check();
      return n;
    } catch (_) {
      await _write(p, old);
      if (JournalFile.ready) JournalFile.write(oldJournal);
      check();
      return -1;
    }
  }

  static Future<int> _write(SharedPreferences p, String text) async {
    final data = parse(text);
    if (data == null) return -1;
    // نتأكد من كل القيم قبل ما نمسح أي شي
    final ok = <String, Object>{};
    for (final e in data.entries) {
      if (!_keep(e.key)) continue;
      final item = e.value;
      if (item is! Map) return -1;
      final t = item['t'];
      final v = item['v'];
      switch (t) {
        case 'b' when v is bool:
          ok[e.key] = v;
        case 'i' when v is int:
          ok[e.key] = v;
        case 'd' when v is num:
          ok[e.key] = v.toDouble();
        case 's' when v is String:
          ok[e.key] = v;
        case 'l' when v is List:
          ok[e.key] = [for (final x in v) '$x'];
        default:
          return -1;
      }
    }
    for (final k in p.getKeys().where(_keep).toList()) {
      // نسخة ما بيها «مذكراتي»: المذكرات اللي بالجهاز تبقى، ما تنمسح
      if (k == 'journal' && !ok.containsKey('journal')) continue;
      await p.remove(k);
    }
    for (final e in ok.entries) {
      final v = e.value;
      if (e.key == 'journal' && v is String && JournalFile.ready) {
        if (JournalFile.write(v)) continue;
      }
      if (v is bool) {
        await p.setBool(e.key, v);
      } else if (v is int) {
        await p.setInt(e.key, v);
      } else if (v is double) {
        await p.setDouble(e.key, v);
      } else if (v is String) {
        await p.setString(e.key, v);
      } else if (v is List<String>) {
        await p.setStringList(e.key, v);
      }
    }
    return ok.length;
  }

  static String fileName(DateTime d) =>
      'aljoodi-backup-${d.year}-${d.month.toString().padLeft(2, '0')}'
      '-${d.day.toString().padLeft(2, '0')}.json';

  /// يسوي الملف ويفتح المشاركة (يحفظه بالملفات أو Drive أو يرسله لنفسه)
  static Future<void> share(SharedPreferences p, {String? subject}) async {
    final now = DateTime.now();
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/${fileName(now)}');
    await f.writeAsString(encode(p, now: now));
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(f.path, mimeType: 'application/json')],
        subject: subject,
      ),
    );
  }

  /// يختار ملف النسخة. null إذا ما اختار شي.
  static Future<String?> pick() async {
    final f = await openFile();
    if (f == null) return null;
    final bytes = await f.readAsBytes();
    if (bytes.length > 8 * 1024 * 1024) return '';
    return utf8.decode(bytes, allowMalformed: true);
  }
}
