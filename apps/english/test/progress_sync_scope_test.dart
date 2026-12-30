import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/data/progress_pull.dart';
import 'package:lelexue_english/data/progress_pull_scope.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/progress_sync_scope.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-215：16.2 恢复后同步接入应用启动。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('未配置服务地址时不创建上传函数', () {
    expect(createProgressUploader(userId: () => 'u1', baseUrl: ''), isNull);
  });

  test('上传函数 POST 到约定路径，非 2xx 抛错', () async {
    final bodies = <Map<String, dynamic>>[];
    var status = 200;
    final up = createProgressUploader(
      userId: () => 'u1',
      sessionToken: () => 'tok',
      baseUrl: 'https://x.test/',
      client: MockClient((req) async {
        expect(req.url.toString(), 'https://x.test$progressSyncPath');
        bodies.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response('', status);
      }),
    )!;
    await up('Unit 1', '{"xp":3}');
    expect(bodies.single['userId'], 'u1');
    expect(bodies.single['unit'], 'Unit 1');
    status = 503;
    await expectLater(up('Unit 1', '{"xp":3}'), throwsStateError);
  });

  testWidgets('启动时补传带待同步标记的单元并清标记', (tester) async {
    await tester.runAsync(() async {
      await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 5));
    });
    final sent = <String>[];
    List<String>? pending;
    await tester.pumpWidget(
      MaterialApp(
        home: ProgressSyncScope(
          uploader: (c, j) async => sent.add(c),
          userId: () => 'u1',
          onFlushed: (p) => pending = p,
          child: const SizedBox(),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    expect(sent, ['Unit 1']);
    expect(pending, isEmpty);
    final dirty = await tester.runAsync(
      () => ProgressStore(unitCode: 'Unit 1').hasPendingSync(),
    );
    expect(dirty, isFalse);
  });

  testWidgets('未登录时不上传，标记保留', (tester) async {
    await tester.runAsync(() async {
      await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 5));
    });
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ProgressSyncScope(
          uploader: (c, j) async => calls++,
          userId: () => null,
          child: const SizedBox(),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    expect(calls, 0);
    final dirty = await tester.runAsync(
      () => ProgressStore(unitCode: 'Unit 1').hasPendingSync(),
    );
    expect(dirty, isTrue);
  });


  testWidgets('启动取回失败：不补传，免得本机旧数据整份替换服务端的', (tester) async {
    await tester.runAsync(() async {
      await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 5));
    });
    final sent = <String>[];
    final client = createProgressPullClient(
      sessionToken: () => 'tok',
      baseUrl: 'https://x.test',
      client: MockClient((_) async => http.Response('boom', 500)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ProgressPullScope(
          client: client,
          userId: () => 'u1',
          unitCodes: () async => ['Unit 1'],
          child: ProgressSyncScope(
            uploader: (c, j) async => sent.add(c),
            userId: () => 'u1',
            child: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    expect(sent, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
