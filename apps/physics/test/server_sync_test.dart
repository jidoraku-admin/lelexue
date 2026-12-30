import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/data/server_sync.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _base = 'https://example.test';

void main() {
  test('进度上传：请求头、路径与载荷符合 S-49-a 契约', () async {
    final reqs = <http.Request>[];
    final c = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', 200);
    });
    final sync = PhysicsProgressSync(
      userId: 'u1',
      sessionToken: () => 'tok-1',
      baseUrl: _base,
      client: c,
    );
    final ok = await sync.sync(const ChapterProgress().withBoss(1).toJson());
    expect(ok, isTrue);
    expect(sync.hasPending, isFalse);
    final r = reqs.single;
    expect(r.url.toString(), '$_base/api/data-platform/progress/sync');
    expect(r.headers['Authorization'], 'Bearer tok-1');
    expect(r.headers.containsKey('X-Lelexue-Session-Token'), isFalse);
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    expect(body['userId'], 'u1');
    expect(body['unit'], 'physics:chapters');
    expect((body['unit'] as String).length <= 32, isTrue);
    expect((body['progress'] as Map)['bosses'], [1]);
    expect(r.body.contains('tok-1'), isFalse);
  });

  test('无令牌或未配置地址：不发请求，保留待同步', () async {
    var n = 0;
    final c = MockClient((r) async {
      n++;
      return http.Response('{}', 200);
    });
    final noToken = PhysicsProgressSync(
      userId: 'u1',
      sessionToken: () => null,
      baseUrl: _base,
      client: c,
    );
    expect(await noToken.sync('{"version":1}'), isFalse);
    expect(noToken.hasPending, isTrue);
    final noGetter = PhysicsProgressSync(
      userId: 'u1',
      sessionToken: null,
      baseUrl: _base,
      client: c,
    );
    expect(await noGetter.sync('{"version":1}'), isFalse);
    final noUrl = PhysicsProgressSync(
      userId: 'u1',
      sessionToken: () => 't',
      baseUrl: '',
      client: c,
    );
    expect(await noUrl.sync('{"version":1}'), isFalse);
    expect(n, 0);
  });

  test('非 2xx 保留重试；401 后令牌不变不再试，令牌变化后再试', () async {
    var status = 500;
    var n = 0;
    var token = 'a';
    final c = MockClient((r) async {
      n++;
      return http.Response('', status);
    });
    final sync = PhysicsProgressSync(
      userId: 'u1',
      sessionToken: () => token,
      baseUrl: _base,
      client: c,
    );
    expect(await sync.sync('{"version":1}'), isFalse);
    expect(sync.hasPending, isTrue);
    status = 401;
    expect(await sync.flush(), isFalse);
    expect(n, 2);
    expect(await sync.flush(), isFalse);
    expect(n, 2, reason: '401 后令牌未变不重试');
    status = 200;
    token = 'b';
    expect(await sync.flush(), isTrue);
    expect(n, 3);
    expect(sync.hasPending, isFalse);
  });

  group('S-81-k 401 重发', () {
    test('两个标签页：A 的令牌被 B 换发，进度推送 401 后用新令牌重发成功', () async {
      final seen = <String>[];
      final c = MockClient((r) async {
        final t = r.headers['Authorization']!;
        seen.add(t);
        return http.Response('', t == 'Bearer new' ? 200 : 401);
      });
      final sync = PhysicsProgressSync(
        userId: 'u1',
        sessionToken: () => 'old',
        renewToken: (failed) async => 'new',
        baseUrl: _base,
        client: c,
      );
      expect(await sync.sync('{"version":1}'), isTrue);
      expect(seen, ['Bearer old', 'Bearer new']);
      expect(sync.hasPending, isFalse, reason: '进度不丢');
    });

    test('真正失效：只重发一次，不死循环，保留待同步', () async {
      var n = 0;
      var renews = 0;
      final sync = PhysicsProgressSync(
        userId: 'u1',
        sessionToken: () => 'dead',
        renewToken: (failed) async {
          renews++;
          return null;
        },
        baseUrl: _base,
        client: MockClient((r) async {
          n++;
          return http.Response('', 401);
        }),
      );
      expect(await sync.sync('{"version":1}'), isFalse);
      expect(n, 1);
      expect(await sync.flush(), isFalse);
      expect(n, 1, reason: '同一令牌 401 后不再发');
      expect(renews, 1);
      var m = 0;
      final s2 = PhysicsProgressSync(
        userId: 'u1',
        sessionToken: () => 'a',
        renewToken: (f) async => 'b',
        baseUrl: _base,
        client: MockClient((r) async {
          m++;
          return http.Response('', 401);
        }),
      );
      expect(await s2.sync('{"version":1}'), isFalse);
      expect(m, 2, reason: '换发后仍 401 只重发一次');
      expect(s2.hasPending, isTrue);
    });

    test('掌握事件发送器：401 后用新令牌重发一次；真失效抛错', () async {
      final seen = <String>[];
      final send = createPhysicsMasterySender(
        sessionToken: () => 'old',
        renewToken: (f) async => 'new',
        baseUrl: _base,
        client: MockClient((r) async {
          seen.add(r.headers['Authorization']!);
          return http.Response(
            '',
            r.headers['Authorization'] == 'Bearer new' ? 200 : 401,
          );
        }),
      )!;
      await send({'k': 1});
      expect(seen, ['Bearer old', 'Bearer new']);
      var n = 0;
      final dead = createPhysicsMasterySender(
        sessionToken: () => 'old',
        renewToken: (f) async => null,
        baseUrl: _base,
        client: MockClient((r) async {
          n++;
          return http.Response('', 401);
        }),
      )!;
      await expectLater(dead({'k': 1}), throwsStateError);
      expect(n, 1);
    });

    test('进度取回：401 后新令牌重取一次', () async {
      final seen = <String>[];
      final pull = PhysicsProgressPull(
        sessionToken: () => 'old',
        renewToken: (f) async => 'new',
        baseUrl: _base,
        client: MockClient((r) async {
          seen.add(r.headers['Authorization']!);
          return http.Response(
            '{"snapshots":[]}',
            r.headers['Authorization'] == 'Bearer new' ? 200 : 401,
          );
        }),
      );
      await pull.pullAndMerge(const ChapterProgress());
      expect(seen, ['Bearer old', 'Bearer new']);
    });
  });

  test('掌握事件发送器：带 Bearer，无令牌抛错且不发请求', () async {
    final reqs = <http.Request>[];
    final c = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', 200);
    });
    String? token = 'tok-2';
    final send = createPhysicsMasterySender(
      sessionToken: () => token,
      baseUrl: _base,
      client: c,
    )!;
    await send({'userId': 'u1', 'subject': 'physics'});
    expect(reqs.single.url.path, '/api/data-platform/mastery/events');
    expect(reqs.single.headers['Authorization'], 'Bearer tok-2');
    token = null;
    await expectLater(send({'userId': 'u1'}), throwsStateError);
    expect(reqs.length, 1);
    expect(
      createPhysicsMasterySender(sessionToken: null, baseUrl: _base),
      isNull,
    );
  });

  testWidgets('从 entry.dart 进入：带令牌会上传已存进度，无令牌不发', (tester) async {
    final user = UserId('sync-student');
    final storage = InMemoryProgressStorage();
    await ChapterProgressRepository(
      storage,
      userId: user,
    ).save(const ChapterProgress().withBoss(1));

    Future<List<http.Request>> run(String? Function()? tokenFn) async {
      final reqs = <http.Request>[];
      final c = MockClient((r) async {
        reqs.add(r);
        return http.Response('{}', 200);
      });
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            expandPractice: true,
            userId: user,
            storage: storage,
            subject: SubjectCode.physics,
            onExit: () {},
            sessionToken: tokenFn,
            httpClient: c,
            dataPlatformBaseUrl: _base,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      return [
        for (final r in reqs)
          if (r.method == 'POST') r,
      ];
    }

    final withToken = await run(() => 'tok-3');
    expect(withToken, isNotEmpty);
    expect(withToken.first.headers['Authorization'], 'Bearer tok-3');
    expect(withToken.first.url.path, '/api/data-platform/progress/sync');
    expect(jsonDecode(withToken.first.body)['userId'], 'sync-student');

    expect(await run(null), isEmpty);
    expect(await run(() => null), isEmpty);
  });

  group('进度取回（S-53-a）', () {
    final t0 = DateTime.utc(2026, 12, 17);
    const remoteJson = {
      'version': 1,
      'slices': ['p1', 'p2'],
      'bosses': [1, 2],
      'lessonSteps': ['ch01-l1:learn'],
    };

    test('mergeChapterProgress：并集，本地不丢', () {
      final local = const ChapterProgress().withBoss(3);
      final m = mergeChapterProgress(local, remoteJson, t0);
      expect(m.bosses, {1, 2, 3});
      expect(m.slices.map((e) => e.name), containsAll(['p1', 'p2']));
      expect(m.lessonSteps, contains('ch01-l1:learn'));
    });

    test('无令牌不发请求；401 后令牌不变不再请求', () async {
      var n = 0;
      final c = MockClient((r) async {
        n++;
        return http.Response('', 401);
      });
      expect(
        await PhysicsProgressPull(
          sessionToken: () => null,
          baseUrl: _base,
          client: c,
        ).pullAndMerge(const ChapterProgress()),
        isNull,
      );
      expect(n, 0);
      final pull = PhysicsProgressPull(
        sessionToken: () => 't',
        baseUrl: _base,
        client: c,
      );
      await pull.pullAndMerge(const ChapterProgress());
      await pull.pullAndMerge(const ChapterProgress());
      expect(n, 1);
    });

    testWidgets('从 entry.dart 进入：新设备空本地取回后显示服务端进度', (tester) async {
      final user = UserId('pull-student');
      final storage = InMemoryProgressStorage();
      final gets = <http.Request>[];
      final c = MockClient((r) async {
        if (r.method == 'GET') {
          gets.add(r);
          return http.Response(
            jsonEncode([
              {
                'unit': 'physics:chapters',
                'progress': remoteJson,
                'updatedAt': t0.toIso8601String(),
              },
              {
                'unit': 'math:chapters',
                'progress': {'x': 1},
                'updatedAt': t0.toIso8601String(),
              },
            ]),
            200,
          );
        }
        return http.Response('{}', 200);
      });
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            expandPractice: true,
            userId: user,
            storage: storage,
            subject: SubjectCode.physics,
            onExit: () {},
            sessionToken: () => 'tok-p',
            httpClient: c,
            dataPlatformBaseUrl: _base,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(gets.single.headers['Authorization'], 'Bearer tok-p');
      expect(gets.single.url.path, '/api/data-platform/progress/snapshots');
      // PH-IN-25：进度存在带版本与册的 scope 下。
      final saved = await ChapterProgressRepository(
        storage,
        userId: user,
        scopeSuffix: PhysicsCatalog.current.scopeSuffix,
      ).load();
      expect(saved.bosses, {1, 2});
      await tester.pumpWidget(const SizedBox());
    });
  });
}
