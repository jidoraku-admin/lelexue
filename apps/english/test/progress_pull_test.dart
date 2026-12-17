import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_pull_scope.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_pull.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-257：登录后从服务端取回进度（hub-contract 第 10 节）。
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

  final base = Uri.parse('https://x.test');

  ProgressPullClient client(
    List<Uri> calls,
    List<Object> serverUnits, {
    String? token = 'tok',
    int status = 200,
  }) {
    return ProgressPullClient(
      subject: SubjectCode.english,
      baseUrl: base,
      tokenOf: () => token,
      httpGet: (uri, headers) async {
        calls.add(uri);
        expect(headers['Authorization'], 'Bearer $token');
        return (status: status, body: jsonEncode(serverUnits));
      },
    );
  }

  Map<String, Object?> snap(String unit, Map<String, Object?> p) => {
    'unit': unit,
    'progress': p,
    'updatedAt': '2026-12-17T08:00:00Z',
  };

  test('新设备空本地：取回后写入服务端进度，且不再上传', () async {
    final calls = <Uri>[];
    final uploads = <String>[];
    final n = await pullAndMergeProgress(
      client(calls, [
        snap('Unit 1', {
          'stars': {'u1-l1': 3},
          'xp': 40,
          'learned': [1, 2],
        }),
        snap('math:Unit 1', {'xp': 99}), // 其他科，丢弃
      ]),
      uploader: (c, j) async => uploads.add(c),
    );
    expect(n, 1);
    expect(calls.single.path, '/api/data-platform/progress/snapshots');
    final p = await const ProgressStore(unitCode: 'Unit 1').load();
    expect(p.xp, 40);
    expect(p.stars['u1-l1'], 3);
    expect(p.learned, [1, 2]);
    expect(uploads, isEmpty);
    expect(await const ProgressStore(unitCode: 'Unit 1').hasPendingSync(), isFalse);
    expect(await const ProgressStore(unitCode: 'math:Unit 1').rawSnapshot(), isNull);
  });

  test('本地与服务端各有部分进度：合并不丢，并上传一次', () async {
    await const ProgressStore(unitCode: 'Unit 1').save(
      Progress(stars: {'a': 2}, xp: 10, learned: [3]),
    );
    final uploads = <String>[];
    final n = await pullAndMergeProgress(
      client([], [
        snap('Unit 1', {
          'stars': {'a': 1, 'b': 3},
          'xp': 30,
          'learned': [1],
        }),
      ]),
      uploader: (c, j) async => uploads.add(c),
    );
    expect(n, 1);
    final store = const ProgressStore(unitCode: 'Unit 1');
    final p = await store.load();
    expect(p.stars, {'a': 2, 'b': 3});
    expect(p.xp, 30);
    expect(p.learned.toSet(), {1, 3});
    expect(uploads, ['Unit 1']);
    expect(await store.hasPendingSync(), isFalse);
  });

  test('本地更完整：不改本地，不写入', () async {
    final store = const ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(stars: {'a': 3}, xp: 50));
    final n = await pullAndMergeProgress(
      client([], [
        snap('Unit 1', {
          'stars': {'a': 1},
          'xp': 10,
        }),
      ]),
    );
    expect(n, 0);
    expect((await store.load()).xp, 50);
  });

  test('无令牌不发请求，本地不变', () async {
    final calls = <Uri>[];
    final n = await pullAndMergeProgress(
      client(calls, [
        snap('Unit 1', {'xp': 5}),
      ], token: null),
    );
    expect(n, 0);
    expect(calls, isEmpty);
    expect(await const ProgressStore(unitCode: 'Unit 1').rawSnapshot(), isNull);
  });

  test('服务端出错：保留本地、不抛错', () async {
    await const ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 7));
    final n = await pullAndMergeProgress(client([], [], status: 503));
    expect(n, 0);
    expect((await const ProgressStore(unitCode: 'Unit 1').load()).xp, 7);
  });

  test('未配置服务地址时不创建取回客户端', () {
    expect(
      createProgressPullClient(baseUrl: '', sessionToken: () => 't'),
      isNull,
    );
  });

  testWidgets('从 entry.dart 进入会取回并刷新单元列表', (tester) async {
    final calls = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('stu-001'),
          subject: SubjectCode.english,
          onExit: () {},
          sessionToken: () => 'tok',
          progressPullClient: client(calls, [
            snap('Unit 1', {'xp': 12}),
          ]),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();
    expect(calls, hasLength(1));
    final p = await tester.runAsync(
      () => const ProgressStore(unitCode: 'Unit 1').load(),
    );
    expect(p!.xp, 12);
  });
}
