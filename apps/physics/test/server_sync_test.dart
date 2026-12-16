import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:lelexue_physics/sync/server_sync.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _base = 'https://dp.example.com';

void main() {
  final user = UserId('stu-1');

  test('掌握事件：带 Bearer 令牌，载荷符合契约', () async {
    final reqs = <http.Request>[];
    final sync = PhysicsServerSync(
      sessionToken: () => 'tok-1',
      baseUrl: _base,
      client: MockClient((r) async {
        reqs.add(r);
        return http.Response('{}', 200);
      }),
    );
    final pub = PhysicsMasteryPublisher(userId: user, sender: sync.sendMastery)
      ..enqueue(const MasteryGrant('physics.ch01.p1', 1));
    expect(await pub.flush(), 1);
    expect(
      reqs.single.url.toString(),
      '$_base/api/data-platform/mastery/events',
    );
    expect(reqs.single.headers['authorization'], 'Bearer tok-1');
    final body = jsonDecode(reqs.single.body) as Map;
    expect(body['userId'], 'stu-1');
    expect(body['subject'], 'physics');
    expect(body['knowledgePointId'], 'physics.ch01.p1');
    expect(body['level'], 1);
    expect(body.containsKey('eventId'), isFalse);
    expect(reqs.single.body.contains('tok-1'), isFalse);
  });

  test('进度上传：unit 带 physics 前缀且不超过 32 字符，带 Bearer', () async {
    final reqs = <http.Request>[];
    final sync = PhysicsServerSync(
      sessionToken: () => 'tok-1',
      baseUrl: _base,
      client: MockClient((r) async {
        reqs.add(r);
        return http.Response('{}', 200);
      }),
    );
    expect(await sync.uploadProgress(user, '{"version":1}'), isTrue);
    expect(reqs.single.url.path, '/api/data-platform/progress/sync');
    expect(reqs.single.headers['authorization'], 'Bearer tok-1');
    final body = jsonDecode(reqs.single.body) as Map;
    expect(body['userId'], 'stu-1');
    expect(body['unit'], startsWith('physics:'));
    expect((body['unit'] as String).length, lessThanOrEqualTo(32));
    expect(body['progress'], {'version': 1});
  });

  test('无令牌、令牌函数为空、未配置地址：不发请求', () async {
    var n = 0;
    final c = MockClient((r) async {
      n++;
      return http.Response('{}', 200);
    });
    for (final s in [
      PhysicsServerSync(sessionToken: () => null, baseUrl: _base, client: c),
      PhysicsServerSync(sessionToken: null, baseUrl: _base, client: c),
      PhysicsServerSync(sessionToken: () => 't', baseUrl: '', client: c),
    ]) {
      expect(await s.uploadProgress(user, '{}'), isFalse);
      await expectLater(s.sendMastery({'a': 1}), throwsStateError);
    }
    expect(n, 0);
  });

  test('非 2xx 保留重试；401 在令牌变化前不再请求', () async {
    var n = 0;
    var status = 500;
    var token = 'a';
    final sync = PhysicsServerSync(
      sessionToken: () => token,
      baseUrl: _base,
      client: MockClient((r) async {
        n++;
        return http.Response('', status);
      }),
    );
    expect(await sync.uploadProgress(user, '{}'), isFalse);
    expect(n, 1);
    expect(await sync.uploadProgress(user, '{}'), isFalse);
    expect(n, 2);
    status = 401;
    expect(await sync.uploadProgress(user, '{}'), isFalse);
    expect(n, 3);
    expect(await sync.uploadProgress(user, '{}'), isFalse);
    expect(n, 3);
    token = 'b';
    status = 200;
    expect(await sync.uploadProgress(user, '{}'), isTrue);
    expect(n, 4);
  });

  test('掌握事件失败时队列保留，恢复后补发', () async {
    var status = 503;
    final sync = PhysicsServerSync(
      sessionToken: () => 't',
      baseUrl: _base,
      client: MockClient((r) async => http.Response('', status)),
    );
    final pub = PhysicsMasteryPublisher(userId: user, sender: sync.sendMastery)
      ..enqueue(const MasteryGrant('physics.ch01.p1', 1));
    expect(await pub.flush(), 0);
    expect(pub.pendingCount, 1);
    status = 200;
    expect(await pub.flush(), 1);
  });

  testWidgets('从 entry.dart 进入：启动即带令牌上传进度', (tester) async {
    final reqs = <http.Request>[];
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: user,
          storage: InMemoryProgressStorage(),
          subject: SubjectCode.physics,
          onExit: () {},
          sessionToken: () => 'tok-e',
          dataPlatformBaseUrl: _base,
          httpClient: MockClient((r) async {
            reqs.add(r);
            return http.Response('{}', 200);
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(reqs, isNotEmpty);
    expect(reqs.first.headers['authorization'], 'Bearer tok-e');
    expect(reqs.first.url.path, '/api/data-platform/progress/sync');
    expect((jsonDecode(reqs.first.body) as Map)['unit'], physicsProgressUnit);
  });

  testWidgets('从 entry.dart 进入：无令牌不发请求', (tester) async {
    var n = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: user,
          storage: InMemoryProgressStorage(),
          subject: SubjectCode.physics,
          onExit: () {},
          sessionToken: () => null,
          dataPlatformBaseUrl: _base,
          httpClient: MockClient((r) async {
            n++;
            return http.Response('{}', 200);
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(n, 0);
  });
}
