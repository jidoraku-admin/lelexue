import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:lelexue_physics/data/platform_sync.dart';
import 'package:lelexue_physics/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const base = 'https://api.example.test';

void main() {
  test('进度上传：请求头、路径、载荷与契约一致，unit 带 physics 前缀', () async {
    final reqs = <http.Request>[];
    final c = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', 200);
    });
    final up = createProgressUploader(
      userId: 'u1',
      sessionToken: () => 'tok-1',
      baseUrl: base,
      client: c,
    )!;
    await up(physicsProgressUnit, const ChapterProgress().toJson());
    expect(reqs, hasLength(1));
    expect(reqs.single.url.toString(), '$base/api/data-platform/progress/sync');
    expect(reqs.single.headers['authorization'], 'Bearer tok-1');
    final body = jsonDecode(reqs.single.body) as Map<String, dynamic>;
    expect(body['userId'], 'u1');
    expect(body['unit'], 'physics:progress');
    expect((body['unit'] as String).length, lessThanOrEqualTo(32));
    expect(body['progress'], isA<Map>());
  });

  test('掌握事件：带 Bearer 令牌；每次发送时取令牌', () async {
    final reqs = <http.Request>[];
    final c = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', 200);
    });
    var token = 'a';
    final send =
        createMasterySender(sessionToken: () => token, baseUrl: base, client: c)!;
    await send({'userId': 'u1', 'subject': 'physics'});
    token = 'b';
    await send({'userId': 'u1', 'subject': 'physics'});
    expect(reqs.first.url.path, '/api/data-platform/mastery/events');
    expect(reqs.first.headers['authorization'], 'Bearer a');
    expect(reqs.last.headers['authorization'], 'Bearer b');
  });

  test('无令牌或未配置地址：不发请求', () async {
    var n = 0;
    final c = MockClient((r) async {
      n++;
      return http.Response('{}', 200);
    });
    final send =
        createMasterySender(sessionToken: () => null, baseUrl: base, client: c)!;
    await expectLater(send({}), throwsA(isA<NoSessionToken>()));
    final sync = PhysicsProgressSyncer(
      uploader: createProgressUploader(
        userId: 'u1',
        sessionToken: () => null,
        baseUrl: base,
        client: c,
      ),
      sessionToken: () => null,
    );
    await sync.submit('{}');
    expect(n, 0);
    expect(sync.hasPending, isTrue);
    expect(
      createMasterySender(sessionToken: () => 't', baseUrl: '', client: c),
      isNull,
    );
  });

  test('非 2xx 保留重试；401 在令牌变化前不重试；403 丢弃快照', () async {
    var status = 500;
    var n = 0;
    final c = MockClient((r) async {
      n++;
      return http.Response('{}', status);
    });
    var token = 't1';
    final sync = PhysicsProgressSyncer(
      uploader: createProgressUploader(
        userId: 'u1',
        sessionToken: () => token,
        baseUrl: base,
        client: c,
      ),
      sessionToken: () => token,
    );
    await sync.submit('{}');
    expect(sync.hasPending, isTrue);
    status = 401;
    await sync.flush();
    expect(n, 2);
    await sync.flush();
    expect(n, 2, reason: '401 后令牌未变不重试');
    token = 't2';
    status = 200;
    await sync.flush();
    expect(n, 3);
    expect(sync.hasPending, isFalse);
    status = 403;
    await sync.submit('{"a":1}');
    expect(sync.hasPending, isFalse);
  });

  testWidgets('从 entry.dart 进入：带令牌时上传进度，无令牌不发', (tester) async {
    final user = UserId('sync-student');
    final storage = InMemoryProgressStorage();
    await ChapterProgressRepository(storage, userId: user)
        .save(const ChapterProgress().withBoss(1));

    Future<List<http.Request>> run(String? Function()? tok) async {
      final reqs = <http.Request>[];
      final c = MockClient((r) async {
        reqs.add(r);
        return http.Response('{}', 200);
      });
      await tester.pumpWidget(MaterialApp(
        home: buildSubjectEntry(
          userId: user,
          storage: storage,
          subject: SubjectCode.physics,
          onExit: () {},
          sessionToken: tok,
          dataPlatformBaseUrl: base,
          httpClient: c,
        ),
      ));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      return reqs;
    }

    final withToken = await run(() => 'tok-x');
    final progressReqs =
        withToken.where((r) => r.url.path.endsWith('/progress/sync')).toList();
    expect(progressReqs, isNotEmpty);
    expect(progressReqs.first.headers['authorization'], 'Bearer tok-x');
    final body = jsonDecode(progressReqs.first.body) as Map<String, dynamic>;
    expect(body['userId'], 'sync-student');
    expect((body['progress'] as Map)['bosses'], [1]);

    expect(await run(null), isEmpty);
    expect(await run(() => null), isEmpty);
  });
}
