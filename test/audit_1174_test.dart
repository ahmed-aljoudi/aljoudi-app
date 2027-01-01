// ١ ك٢ ٢٠٢٧ (أحمد: «راجع البرنامج وطلع المشاكل والاغلاط»): فحوص الأغلاط اللي تصلّحت لـ 1.17.4
import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/data/ayah_reciters.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/services/ayah_audio_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:aljoodi/services/backup_service.dart';
import 'package:aljoodi/services/journal_file.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('jr');
    JournalFile.dir = tmp.path;
  });
  tearDown(() {
    JournalFile.dir = null;
    tmp.deleteSync(recursive: true);
  });

  test(
    '«مذكراتي» بملف لحالها، مو ويا الإعدادات اللي تدخل بنسخة Google',
    () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      final s = SettingsService(p);
      await s.saveJournalEntry(JournalEntry('1', DateTime(2027, 1, 1), 'سرّي'));
      expect(p.getKeys().contains('journal'), isFalse);
      expect(
        File('${tmp.path}/journal.json').readAsStringSync(),
        contains('سرّي'),
      );
      expect(SettingsService(p).journal.single.text, 'سرّي');
      // قواعد نسخة Google تشمل الإعدادات والقاعدة بس، مو ملفات التطبيق
      for (final f in ['backup_rules.xml', 'data_extraction_rules.xml']) {
        final x = File('android/app/src/main/res/xml/$f').readAsStringSync();
        expect(x, isNot(contains('domain="file"')), reason: f);
        expect(x, isNot(contains('domain="root"')), reason: f);
      }
    },
  );

  test('المذكرات القديمة تنتقل للملف مرة وحدة وتنشال من الإعدادات', () async {
    SharedPreferences.setMockInitialValues({
      'journal': jsonEncode([
        JournalEntry('7', DateTime(2026, 12, 31), 'قديمة').toJson(),
      ]),
    });
    final p = await SharedPreferences.getInstance();
    final s = SettingsService(p);
    expect(s.journal.single.text, 'قديمة');
    expect(p.getKeys().contains('journal'), isFalse);
    expect(JournalFile.read(), contains('قديمة'));
  });

  test(
    'النسخة اليدوية: المذكرات بس إذا اختار، والاسترجاع يرجّعها للملف',
    () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      final s = SettingsService(p);
      await s.saveJournalEntry(JournalEntry('1', DateTime(2027, 1, 1), 'هلا'));
      expect(BackupService.encode(p), isNot(contains('هلا')));
      await s.setJournalInBackup(true);
      final on = BackupService.encode(p);
      expect(on, contains('هلا'));
      JournalFile.write(null);
      expect(
        await BackupService.restore(p, on, check: s.reloadAll),
        greaterThan(0),
      );
      expect(JournalFile.read(), contains('هلا'));
      expect(p.getKeys().contains('journal'), isFalse);
      expect(SettingsService(p).journal.single.text, 'هلا');
    },
  );

  test('قيمة مكان أو دقائق تالفة ما توقف فتح التطبيق', () async {
    SharedPreferences.setMockInitialValues({
      'customPlace': '{not json',
      'offsets': '[1,2',
    });
    final p = await SharedPreferences.getInstance();
    final s = SettingsService(p);
    expect(s.customPlace, isNull);
    expect(s.offsets.values.every((v) => v == 0), isTrue);
  });

  test('النصوص الجديدة موجودة بكل اللغات', () {
    for (final l in kLanguages) {
      for (final k in [
        'tarteel_fallback',
        'tarteel_fallback_silent',
        'journal_backup_hint',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
    }
  });

  test('صوت الآية: ينكتب وهو ينزل، والكبير جداً أو الناقص ما ينحفظ', () async {
    final dir = Directory.systemTemp.createTempSync('ayah_cap');
    AyahAudioStore.debugDir = dir;
    final mp3 = [0x49, 0x44, 0x33, ...List.filled(2000, 1)];
    AyahAudioStore.clientFactory = () => MockClient.streaming((req, _) async {
      if (req.url.path.endsWith('2.mp3')) {
        return http.StreamedResponse(Stream.value(mp3), 200);
      }
      // ملف أكبر من الحد وبلا طول معروف: ينقطع وينمسح
      return http.StreamedResponse(
        Stream.fromIterable(
          List.generate(25, (_) => List.filled(1024 * 1024, 0x49)),
        ),
        200,
      );
    });
    final r = kAyahReciters.first;
    final c = AyahAudioStore.newClient();
    expect(await AyahAudioStore.saveOne(c, r, 2), isTrue);
    expect(AyahAudioStore.localFile(r.id, 2), isNotNull);
    expect(await AyahAudioStore.saveOne(c, r, 3), isFalse);
    expect(AyahAudioStore.localFile(r.id, 3), isNull);
    final parts = dir
        .listSync(recursive: true)
        .where((f) => f.path.endsWith('.part'));
    expect(parts, isEmpty);
    AyahAudioStore.debugDir = null;
    AyahAudioStore.clientFactory = http.Client.new;
    dir.deleteSync(recursive: true);
  });
}
