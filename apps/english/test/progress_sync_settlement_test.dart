import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/progress_sync_scope.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-682：一局玩法结算页出现时立即补传待同步进度（与启动补传分开文件，避免共用状态干扰）。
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

  testWidgets('结算页出现时立即补传待同步进度（EN-T-682）', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ProgressSyncScope(
          uploader: (c, j) async => sent.add(c),
          userId: () => 'u1',
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => ProgressSyncScope.flushNow(context),
              child: const Text('settle'),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    expect(sent, isEmpty);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    sent.clear();
    await tester.runAsync(() async {
      await ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 8));
    });
    // 确认已存入待同步标记再点结算。
    expect(
      await tester.runAsync(
        () => ProgressStore(unitCode: 'Unit 1').hasPendingSync(),
      ),
      isTrue,
    );
    for (var i = 0; i < 40 && sent.isEmpty; i++) {
      // 补传可能正与启动那一轮撞车而直接返回，所以在没有上传前反复点。
      if (i < 3) await tester.tap(find.text('settle'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    expect(sent, ['Unit 1']);
  });
}
