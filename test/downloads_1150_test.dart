import 'dart:io';

import 'package:aljoodi/services/audio_downloads.dart';
import 'package:aljoodi/services/media_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _Paths(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationDocumentsPath() async => dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

/// ١.١٥.٠ (أحمد فكرة ١٦): التنزيل يكمل من وين وقف، وما يخلي ملف ناقص
void main() {
  late Directory dir;
  const m = Moshaf(1, 'حفص', 'https://x/', {1, 2, 3});
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dl1150');
    PathProviderPlatform.instance = _Paths(dir.path);
  });
  tearDown(() => AudioDownloads.clientFactory = http.Client.new);

  test(
    'ملف ناقص (النت انقطع) ما ينحسب منزّل، والمرة الثانية يكمل بـRange',
    () async {
      final full = List<int>.generate(1000, (i) => i % 256);
      var calls = 0;
      String? range;
      AudioDownloads.clientFactory = () => MockClient.streaming((req, _) async {
        calls++;
        range = req.headers['Range'];
        if (calls == 1) {
          // يرجّع نص الملف بس مع إنه قال ١٠٠٠
          return http.StreamedResponse(
            Stream.value(full.sublist(0, 400)),
            200,
            contentLength: 1000,
          );
        }
        return http.StreamedResponse(
          Stream.value(full.sublist(400)),
          206,
          contentLength: 600,
        );
      });
      await expectLater(
        AudioDownloads.download(1, m, 2),
        throwsA(isA<HttpException>()),
      );
      expect(await AudioDownloads.localPath(1, m, 2), isNull);
      expect(await AudioDownloads.downloaded(1, m), isEmpty);
      await AudioDownloads.download(1, m, 2);
      expect(range, 'bytes=400-');
      final p = await AudioDownloads.localPath(1, m, 2);
      expect(p, isNotNull);
      expect(File(p!).readAsBytesSync(), full);
    },
  );
}
