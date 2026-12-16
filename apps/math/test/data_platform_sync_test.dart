// MA-45-a：令牌、进度上传与掌握事件（hub-contract §9）。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/mastery/mastery_publisher.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/sync/data_platform_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

DataPlatformClient _client(http.Client c, String? Function() token) =>
    DataPlatformClient(
        baseUrl: Uri.parse('https://dp.example.com/'),
        sessionToken: token,
        client: c);

void main() {
  test('进度上传：Bearer 头、unit 带 math 前缀、载荷正确', () async {
    final reqs = <http.Request>[];
    final mock = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', 200);
    });
    final s = ProgressSyncer(
        userId: UserId('stu-001'), client: _client(mock, () => 'tok-1'));
    final ok = await s.sync({'version': 1, 'xp': 30, 'awarded': ['a']});
    expect(ok, isTrue);
    expect(reqs, hasLength(1));
    expect(reqs.single.url.toString(),
        'https://dp.example.com/api/data-platform/progress/sync');
    expect(reqs.single.headers['authorization'], 'Bearer tok-1');
    final body = jsonDecode(reqs.single.body) as Map;
    expect(body['userId'], 'stu-001');
    expect(body['unit'], startsWith('math:'));
    expect((body['unit'] as String).length, lessThanOrEqualTo(32));
    expect((body['progress'] as Map)['xp'], 30);
  });

  test('无令牌不发请求，保留待同步；有令牌后补传', () async {
    var n = 0;
    final mock = MockClient((r) async {
      n++;
      return http.Response('', 200);
    });
    String? tok;
    final s =
        ProgressSyncer(userId: UserId('u'), client: _client(mock, () => tok));
    expect(await s.sync({'xp': 1}), isFalse);
    expect(n, 0);
    expect(s.hasPending, isTrue);
    tok = 't';
    expect(await s.sync({'xp': 2}), isTrue);
    expect(n, 1);
    expect(s.hasPending, isFalse);
  });

  test('非 2xx 保留待同步；401 在令牌变化前不再请求', () async {
    var n = 0;
    var code = 500;
    final mock = MockClient((r) async {
      n++;
      return http.Response('', code);
    });
    var tok = 'a';
    final s =
        ProgressSyncer(userId: UserId('u'), client: _client(mock, () => tok));
    expect(await s.sync({'xp': 1}), isFalse);
    expect(s.hasPending, isTrue);
    code = 401;
    expect(await s.sync({'xp': 2}), isFalse);
    expect(n, 2);
    expect(await s.sync({'xp': 3}), isFalse);
    expect(n, 2, reason: '同一令牌被 401 后不再重试');
    tok = 'b';
    code = 200;
    expect(await s.sync({'xp': 4}), isTrue);
    expect(n, 3);
  });

  test('掌握事件：带 Bearer 头，subject=math', () async {
    final reqs = <http.Request>[];
    final mock = MockClient((r) async {
      reqs.add(r);
      return http.Response('', 200);
    });
    final p = MasteryPublisher(
        userId: UserId('stu-001'),
        sender: masterySenderFor(_client(mock, () => 'tok-9')));
    p.enqueue([
      MasteryDraft(
          knowledgePointId: 'math.g3.v1.u01.k001',
          level: 1,
          attempts: 3,
          correct: 3)
    ]);
    expect(await p.flush(), 1);
    expect(reqs.single.url.path, '/api/data-platform/mastery/events');
    expect(reqs.single.headers['authorization'], 'Bearer tok-9');
    expect(jsonDecode(reqs.single.body)['subject'], 'math');
  });

  test('掌握事件无令牌不发请求，队列保留', () async {
    var n = 0;
    final mock = MockClient((r) async {
      n++;
      return http.Response('', 200);
    });
    final p = MasteryPublisher(
        userId: UserId('u'),
        sender: masterySenderFor(_client(mock, () => null)));
    p.enqueue([
      MasteryDraft(
          knowledgePointId: 'math.g3.v1.u01.k001',
          level: 1,
          attempts: 3,
          correct: 3)
    ]);
    expect(await p.flush(), 0);
    expect(n, 0);
    expect(p.pendingCount, 1);
  });

  test('未配置地址或未传令牌函数时不创建客户端', () {
    expect(createDataPlatformClient(sessionToken: () => 't', baseUrl: ''),
        isNull);
    expect(
        createDataPlatformClient(
            sessionToken: null, baseUrl: 'https://dp.example.com'),
        isNull);
  });

  testWidgets('从 buildSubjectEntry 进入：启动补传本地进度，带令牌', (tester) async {
    final reqs = <http.Request>[];
    final mock = MockClient((r) async {
      reqs.add(r);
      return http.Response('', 200);
    });
    final storage = InMemoryProgressStorage();
    final entry = buildSubjectEntry(
      userId: UserId('stu-001'),
      subject: SubjectCode.math,
      onExit: () {},
      sessionToken: () => 'tok-e',
    ) as MathEntry;
    // 构建期读不到环境变量里的地址，故用同一入口类并注入客户端，验证 entry 路径上的接线。
    expect(entry.sessionToken!(), 'tok-e');
    await tester.pumpWidget(MaterialApp(
      home: MathEntry(
        userId: UserId('stu-001'),
        onExit: () {},
        storage: storage,
        sessionToken: entry.sessionToken,
        dataPlatform: _client(mock, entry.sessionToken!),
      ),
    ));
    await tester.runAsync(() => Future<void>.delayed(
        const Duration(milliseconds: 50)));
    await tester.pump();
    expect(reqs, hasLength(1));
    expect(reqs.single.headers['authorization'], 'Bearer tok-e');
    expect(reqs.single.url.path, '/api/data-platform/progress/sync');
  });

  testWidgets('入口无令牌：不发任何请求', (tester) async {
    var n = 0;
    final mock = MockClient((r) async {
      n++;
      return http.Response('', 200);
    });
    await tester.pumpWidget(MaterialApp(
      home: MathEntry(
        userId: UserId('stu-001'),
        onExit: () {},
        storage: InMemoryProgressStorage(),
        dataPlatform: _client(mock, () => null),
      ),
    ));
    await tester.runAsync(() => Future<void>.delayed(
        const Duration(milliseconds: 50)));
    expect(n, 0);
  });
}
