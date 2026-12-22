import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/services/quran_text_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _Paths(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

/// شرط QuranEnc: نعرض آخر إصدار. السورة المحفوظة تتحدث لما يطلع إصدار
/// أحدث، وبدون نت تبقى النسخة اللي بالموبايل.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  var version = '1.0.1';
  var text = 'نص قديم';
  var online = true;
  var calls = 0;

  final client = MockClient((req) async {
    calls++;
    if (!online) throw const SocketException('offline');
    if (req.url.path.contains('/translations/list/')) {
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'translations': [
              {'key': 'arabic_mokhtasar', 'version': version},
            ],
          }),
        ),
        200,
      );
    }
    return http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'result': [
            {'aya': '1', 'translation': text},
          ],
        }),
      ),
      200,
    );
  });

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('qenc');
    PathProviderPlatform.instance = _Paths(tmp.path);
    QuranTextApi.clearMemory();
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<List<String>> read() => http.runWithClient(
    () => QuranTextApi.surah('qenc:arabic_mokhtasar', 1),
    () => client,
  );

  test('إصدار جديد: السورة المحفوظة تتحدث، وبدون نت تبقى مثل ما هي', () async {
    expect(await read(), ['نص قديم']);
    final dir = Directory('${tmp.path}/quran_text');
    expect(
      File('${dir.path}/qenc:arabic_mokhtasar_1.v').readAsStringSync(),
      '1.0.1',
    );

    // نفس الإصدار: من الموبايل بدون تنزيل جديد للنص
    QuranTextApi.clearMemory();
    text = 'نص جديد';
    expect(await read(), ['نص قديم']);

    // طلع إصدار أحدث وقائمة الإصدارات صار عمرها أكثر من ٣٠ يوم
    version = '1.0.2';
    File(
      '${dir.path}/_qenc_versions.json',
    ).setLastModifiedSync(DateTime.now().subtract(const Duration(days: 40)));
    QuranTextApi.clearMemory();
    await read(); // هنا تنعرف بالخلفية
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // بدون نت: نبقى على المحفوظ بدون خطأ
    online = false;
    QuranTextApi.clearMemory();
    await http
        .runWithClient(() async {
          // نرجّع الإصدار المعروف من الملف
          return QuranTextApi.surah('qenc:arabic_mokhtasar', 1);
        }, () => client)
        .then((l) => expect(l, ['نص قديم']));

    // رجع النت: ينجاب الإصدار الجديد
    online = true;
    QuranTextApi.clearMemory();
    expect(await read(), ['نص جديد']);
    expect(
      File('${dir.path}/qenc:arabic_mokhtasar_1.v').readAsStringSync(),
      '1.0.2',
    );
    expect(calls, greaterThan(0));
  });
}
