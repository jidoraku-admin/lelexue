import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/user_scope.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/data/progress_pull.dart';
import 'package:lelexue_english/data/progress_pull_scope.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-257：登录后从服务端取回进度（hub-contract.md 第 10 节）。
void main() {
  // 入口先让本地数据属于当前学生（读存储）；这里直接标成已就绪，测试不关心换学生。
  setUp(() => markEnglishUserScopedForTest('stu-001'));
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  String snapshots(List<Map<String, Object?>> items) => jsonEncode(items);

  Map<String, Object?> snap(String unit, Map<String, Object?> p) => {
    'unit': unit,
    'progress': p,
    'updatedAt': '2026-12-17T10:00:00Z',
  };

  test('新设备空本地：取回后本地显示服务端进度，且不再回传', () async {
    final seen = <http.Request>[];
    final client = createProgressPullClient(
      sessionToken: () => 'tok',
      baseUrl: 'https://x.test',
      client: MockClient((req) async {
        seen.add(req);
        return http.Response(
          snapshots([
            snap('Unit 1', {
              'stars': {'u1-l1': 3},
              'xp': 40,
              'learned': [1, 2],
            }),
            snap('math:Unit 1', {'xp': 999}),
          ]),
          200,
        );
      }),
    );
    final changed = await pullAndMergeProgress(
      client: client,
      unitCodes: ['Unit 1', 'Unit 2'],
    );
    expect(changed, ['Unit 1']);
    expect(seen.single.url.path, '/api/data-platform/progress/snapshots');
    expect(seen.single.headers['Authorization'], 'Bearer tok');
    final store = const ProgressStore(unitCode: 'Unit 1');
    final p = await store.load();
    expect(p.stars['u1-l1'], 3);
    expect(p.xp, 40);
    expect(p.learned, [1, 2]);
    expect(await store.hasPendingSync(), isFalse);
    // 其他科的快照不落本地。
    expect(await const ProgressStore(unitCode: 'Unit 2').rawSnapshot(), isNull);
  });

  test('本地与服务端各有部分进度：合并不丢，并标记待回传', () async {
    final store = const ProgressStore(unitCode: 'Unit 1');
    await store.save(
      Progress(
        stars: {'u1-l1': 2, 'u1-l2': 3},
        xp: 10,
        learned: [1],
        acceptancePassed: true,
      ),
    );
    await store.markSynced();
    final client = createProgressPullClient(
      sessionToken: () => 'tok',
      baseUrl: 'https://x.test',
      client: MockClient(
        (_) async => http.Response(
          snapshots([
            snap('Unit 1', {
              'stars': {'u1-l1': 3, 'u1-l3': 1},
              'xp': 30,
              'learned': [2],
            }),
          ]),
          200,
        ),
      ),
    );
    final changed = await pullAndMergeProgress(
      client: client,
      unitCodes: ['Unit 1'],
    );
    expect(changed, ['Unit 1']);
    final p = await store.load();
    expect(p.stars, {'u1-l1': 3, 'u1-l2': 3, 'u1-l3': 1});
    expect(p.xp, 30);
    expect(p.learned.toSet(), {1, 2});
    expect(p.acceptancePassed, isTrue);
    expect(await store.hasPendingSync(), isTrue);
  });

  test('本地已包含服务端全部进度：不改动本地', () async {
    final store = const ProgressStore(unitCode: 'Unit 1');
    await store.save(Progress(stars: {'u1-l1': 3}, xp: 50));
    await store.markSynced();
    final client = createProgressPullClient(
      sessionToken: () => 'tok',
      baseUrl: 'https://x.test',
      client: MockClient(
        (_) async => http.Response(
          snapshots([
            snap('Unit 1', {
              'stars': {'u1-l1': 2},
              'xp': 20,
            }),
          ]),
          200,
        ),
      ),
    );
    final changed = await pullAndMergeProgress(
      client: client,
      unitCodes: ['Unit 1'],
    );
    expect(changed, isEmpty);
    expect((await store.load()).xp, 50);
  });

  test('无令牌或未配置地址不发请求；断网保留本地', () async {
    var calls = 0;
    final mock = MockClient((_) async {
      calls++;
      return http.Response('[]', 200);
    });
    await const ProgressStore(unitCode: 'Unit 1').save(Progress(xp: 7));
    expect(
      await pullAndMergeProgress(
        client: createProgressPullClient(
          sessionToken: () => null,
          baseUrl: 'https://x.test',
          client: mock,
        ),
        unitCodes: ['Unit 1'],
      ),
      isEmpty,
    );
    expect(
      await pullAndMergeProgress(
        client: createProgressPullClient(
          sessionToken: () => 'tok',
          baseUrl: '',
          client: mock,
        ),
        unitCodes: ['Unit 1'],
      ),
      isEmpty,
    );
    expect(calls, 0);
    expect(
      await pullAndMergeProgress(
        client: createProgressPullClient(
          sessionToken: () => 'tok',
          baseUrl: 'https://x.test',
          client: MockClient(
            (_) async => throw http.ClientException('offline'),
          ),
        ),
        unitCodes: ['Unit 1'],
      ),
      isEmpty,
    );
    expect((await const ProgressStore(unitCode: 'Unit 1').load()).xp, 7);
  });

  testWidgets('ProgressPullScope：取回完成后递增刷新信号并完成 doneOf', (tester) async {
    final client = createProgressPullClient(
      sessionToken: () => 'tok',
      baseUrl: 'https://x.test',
      client: MockClient(
        (_) async => http.Response(
          snapshots([
            snap('Unit 1', {'xp': 12}),
          ]),
          200,
        ),
      ),
    );
    var generation = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: ProgressPullScope(
          client: client,
          userId: () => 'u1',
          unitCodes: () async => ['Unit 1'],
          child: Builder(
            builder: (context) {
              generation = ProgressRefresh.generationOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(generation, 1);
    final p = await tester.runAsync(
      () => const ProgressStore(unitCode: 'Unit 1').load(),
    );
    expect(p!.xp, 12);
  });

  testWidgets('未登录（userId 为 null）不取回', (tester) async {
    var calls = 0;
    final client = createProgressPullClient(
      sessionToken: () => 'tok',
      baseUrl: 'https://x.test',
      client: MockClient((_) async {
        calls++;
        return http.Response('[]', 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ProgressPullScope(
          client: client,
          userId: () => null,
          unitCodes: () async => ['Unit 1'],
          child: const SizedBox(),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    expect(calls, 0);
  });

  testWidgets('从 entry.dart 进入会挂载取回作用域', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('stu-001'),
          subject: SubjectCode.english,
          onExit: () {},
          sessionToken: () => null,
        ),
      ),
    );
    expect(find.byType(ProgressPullScope), findsOneWidget);
  });
}
