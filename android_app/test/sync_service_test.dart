import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lingodiary_app/services/auth_service.dart';
import 'package:lingodiary_app/services/sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  late Directory dir;
  late int clients;
  late int running;
  late int mostRunning;
  late List<String> requested;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'server_url': 'http://server'});
    AuthService.cachedToken = 'token';
    dir = await Directory.systemTemp.createTemp('sync_test');
    binding.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (_) async => dir.path);
    clients = running = mostRunning = 0;
    requested = [];
  });

  tearDown(() => dir.delete(recursive: true));

  Future<int> download({String? failing, void Function(int, int)? onProgress}) =>
      http.runWithClient(
        () => SyncService.syncFromServer(onProgressCount: onProgress),
        () {
          clients++;
          return MockClient((request) async {
            if (request.url.path == '/api/sync/manifest') {
              final files = List.generate(
                  20, (i) => '{"path": "TPRS/$i.mp3", "size": 1, "mtime": 1}');
              return http.Response('{"manifest": [${files.join(',')}]}', 200);
            }
            final name = request.url.pathSegments.last;
            requested.add(name);
            running++;
            if (running > mostRunning) mostRunning = running;
            await Future<void>.delayed(const Duration(milliseconds: 5));
            running--;
            if (name == failing) throw http.ClientException('offline');
            return http.Response(name, 200);
          });
        },
      );

  test('downloads a few files at a time over the same connections', () async {
    final progress = <int>[];
    expect(await download(onProgress: (done, _) => progress.add(done)), 20);
    expect(progress, List.generate(20, (i) => i + 1));
    expect(mostRunning, 4);
    expect(clients, 2); // the manifest, then all of the files
    for (var i = 0; i < 20; i++) {
      expect(File('${dir.path}/output/TPRS/$i.mp3').readAsStringSync(), '$i.mp3');
    }
  });

  test('downloads only what is missing', () async {
    await download();
    requested.clear();
    File('${dir.path}/output/TPRS/7.mp3').deleteSync();
    expect(await download(), 1);
    expect(requested, ['7.mp3']);
  });

  test('stops when the connection is lost', () async {
    await expectLater(download(failing: '5.mp3'), throwsException);
    expect(requested.length, lessThan(12));
  });
}
