// MA-45-a：进度与掌握事件带令牌上传（契约 hub-contract.md §9）。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/mastery/mastery_publisher.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/sync/server_sync.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _base = 'https://dp.example.com';

MockClient _mock(List<http.Request> log, {int status = 200}) =>
    MockClient((req) async {
      log.add(req);
      // 取回接口：服务端还没有进度时返回空列表（其余请求回 {}）。
      return http.Response(req.method == 'GET' ? '[]' : '{}', status);
    });

void main() {
  test('带令牌：进度上传请求头与载荷正确，unit 加 math 前缀', () async {
    final log = <http.Request>[];
    final c = DataPlatformClient(
      baseUrl: _base,
      sessionToken: () => 'tok-1',
      client: _mock(log),
    );
    final up = ProgressUploader(userId: 'stu-1', client: c);
    expect(await up.submit({'version': 1, 'xp': 30}), isTrue);
    expect(log, hasLength(1));
    final r = log.single;
    expect(r.url.toString(), '$_base/api/data-platform/progress/sync');
    expect(r.headers['Authorization'], 'Bearer tok-1');
    expect(r.headers.containsKey('X-Lelexue-Session-Token'), isFalse);
    final body = jsonDecode(r.body) as Map;
    expect(body['userId'], 'stu-1');
    expect(body['unit'], 'math:all');
    expect((body['unit'] as String).length, lessThanOrEqualTo(32));
    expect(body['progress'], {'version': 1, 'xp': 30});
    expect(up.hasPending, isFalse);
  });

  test('带令牌：掌握事件发到 mastery/events，含 Bearer', () async {
    final log = <http.Request>[];
    final c = DataPlatformClient(
      baseUrl: _base,
      sessionToken: () => 'tok-2',
      client: _mock(log),
    );
    final p = MasteryPublisher(
      userId: UserId('stu-1'),
      sender: c.sendMastery,
      now: () => DateTime.utc(2026, 12, 17),
    );
    p.enqueue([
      const MasteryDraft(
        knowledgePointId: 'math.g3.v1.u01.k001',
        level: 1,
        attempts: 3,
        correct: 3,
      ),
    ]);
    expect(await p.flush(), 1);
    expect(log.single.url.path, '/api/data-platform/mastery/events');
    expect(log.single.headers['Authorization'], 'Bearer tok-2');
    final body = jsonDecode(log.single.body) as Map;
    expect(body['subject'], 'math');
    expect(body.containsKey('eventId'), isFalse);
  });

  test('无令牌 / 未配置地址：不发请求，进度保留待同步', () async {
    final log = <http.Request>[];
    String? token;
    final c = DataPlatformClient(
      baseUrl: _base,
      sessionToken: () => token,
      client: _mock(log),
    );
    final up = ProgressUploader(userId: 'stu-1', client: c);
    expect(await up.submit({'xp': 1}), isFalse);
    expect(log, isEmpty);
    expect(up.hasPending, isTrue);
    token = 'tok-3'; // 登录后再试
    expect(await up.flush(), isTrue);
    expect(log, hasLength(1));

    final c2 = DataPlatformClient(
      baseUrl: '',
      sessionToken: () => 'tok',
      client: _mock(log),
    );
    expect(
      await ProgressUploader(userId: 'u', client: c2).submit({'xp': 1}),
      isFalse,
    );
    expect(log, hasLength(1));
  });

  test('非 2xx 保留重试；401 在令牌不变时不再发请求，令牌变化后再试', () async {
    final log = <http.Request>[];
    var status = 500;
    var token = 'old';
    final c = DataPlatformClient(
      baseUrl: _base,
      sessionToken: () => token,
      client: MockClient((req) async {
        log.add(req);
        return http.Response('', status);
      }),
    );
    final up = ProgressUploader(userId: 'u', client: c);
    expect(await up.submit({'xp': 5}), isFalse);
    expect(up.hasPending, isTrue);
    status = 200;
    expect(await up.flush(), isTrue);
    expect(log, hasLength(2));

    status = 401;
    expect(await up.submit({'xp': 6}), isFalse);
    expect(log, hasLength(3));
    expect(await up.flush(), isFalse); // 同一令牌，不再请求
    expect(log, hasLength(3));
    token = 'new';
    status = 200;
    expect(await up.flush(), isTrue);
    expect(log, hasLength(4));
    expect(log.last.headers['Authorization'], 'Bearer new');
  });

  test('400/403 只记一次本地日志，不含令牌', () async {
    final logs = <String>[];
    final c = DataPlatformClient(
      baseUrl: _base,
      sessionToken: () => 'secret-token',
      client: _mock([], status: 403),
      log: logs.add,
    );
    for (var i = 0; i < 3; i++) {
      await expectLater(c.post('/x', {}), throwsStateError);
    }
    expect(logs, hasLength(1));
    expect(logs.single.contains('secret-token'), isFalse);
  });

  testWidgets('从入口进入：带令牌自动上传进度；无令牌不发', (tester) async {
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(
      storage,
      userId: UserId('stu-9'),
    ).save(MathProgress(xp: 40, awarded: {'a'}).toLedger());

    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(
          userId: UserId('stu-9'),
          storage: storage,
          onExit: () {},
          sessionToken: () => 'tok-9',
          dataPlatformBaseUrl: _base,
          httpClient: _mock(log),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // MA-47：进入后另有一次 GET 取回，这里只看上传。
    final posts = log.where((r) => r.method == 'POST').toList();
    expect(posts, hasLength(1));
    expect(posts.single.headers['Authorization'], 'Bearer tok-9');
    final body = jsonDecode(posts.single.body) as Map;
    expect(body['userId'], 'stu-9');
    expect((body['progress'] as Map)['xp'], 40);

    final log2 = <http.Request>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(
          key: UniqueKey(),
          userId: UserId('stu-9'),
          storage: storage,
          onExit: () {},
          sessionToken: () => null,
          dataPlatformBaseUrl: _base,
          httpClient: _mock(log2),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(log2, isEmpty);
  });

  test('buildSubjectEntry 接受可选 sessionToken', () {
    final w = buildSubjectEntry(
      userId: UserId('stu-1'),
      subject: SubjectCode.math,
      onExit: () {},
      sessionToken: () => null,
    );
    // MA-49-a：入口外包一层目录加载门。
    expect(w, isA<MathCatalogGate>());
    final entry = (w as MathCatalogGate).child;
    expect(entry, isA<MathEntry>());
    expect((entry as MathEntry).sessionToken, isNotNull);
  });
}
