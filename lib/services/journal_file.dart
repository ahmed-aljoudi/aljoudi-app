import 'dart:io';

/// ١ ك٢ ٢٠٢٧ (فحص الخصوصية): «مذكراتي» كانت محفوظة ويا الإعدادات، وملف
/// الإعدادات كله يدخل بنسخة Google الاحتياطية ونقل الهاتف، حتى لو
/// «احفظها مع النسخة الاحتياطية» مطفأ. هسه بملف لحالها بمجلد التطبيق، وهذا
/// المجلد ما يدخل بنسخة Google (القواعد تشمل الإعدادات والقاعدة بس).
/// تدخل بنسختنا اليدوية بس إذا اختار.
class JournalFile {
  JournalFile._();

  /// مجلد التطبيق (يتعيّن وقت التشغيل). null = ما نعرف المجلد (الاختبارات
  /// أو شاشة القفل): نرجع للطريقة القديمة ويا الإعدادات.
  static String? dir;

  static File? get _file => dir == null ? null : File('$dir/journal.json');

  static bool get ready => dir != null;

  /// نص المذكرات (JSON)، أو null إذا ماكو
  static String? read() {
    final f = _file;
    if (f == null) return null;
    try {
      return f.existsSync() ? f.readAsStringSync() : null;
    } catch (_) {
      return null;
    }
  }

  /// يكتب المذكرات بأمان (ملف مؤقت ثم تبديل). null يمسحها. صح = انكتبت.
  static bool write(String? json) {
    final f = _file;
    if (f == null) return false;
    try {
      if (json == null) {
        if (f.existsSync()) f.deleteSync();
        return true;
      }
      final tmp = File('${f.path}.tmp');
      tmp.writeAsStringSync(json, flush: true);
      tmp.renameSync(f.path);
      return true;
    } catch (_) {
      return false;
    }
  }
}
