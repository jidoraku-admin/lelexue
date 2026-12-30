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

/// 启动取回失败后：不上传；网络恢复回到前台时重试取回，成功再补传（单独成文件，避开与其他补传测试同文件时的异步干扰）。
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

  testWidgets('启动取回失败：不补传；网络恢复后重试取回成功再补传', (tester) async {
    await tester.runAsync(() async {
      await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 5));
    });
    final sent = <String>[];
    var pullUp = false;
    final client = createProgressPullClient(
      sessionToken: () => 'tok',
      baseUrl: 'https://x.test',
      client: MockClient(
        (_) async =>
            pullUp ? http.Response('[]', 200) : http.Response('boom', 500),
      ),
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
    // 网络恢复后回到前台：先重试取回，成功再补传，本次学习的进度不会一直传不上去。
    pullUp = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    expect(sent, ['Unit 1']);
    await tester.pumpWidget(const SizedBox());
  });
}
