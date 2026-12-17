// MA-47：登录后从服务端取回进度（契约 hub-contract.md 第 10 节）。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_pull.dart';
import 'package:shared/progress/progress_store.dart';

const _base = 'https://dp.example.com';

String _snap(Map<String, Object?> progress) => jsonEncode([
  {
    'unit': 'math:all',
    'progress': progress,
    'updatedAt': '2026-12-17T10:00:00Z',
  },
  {
    'unit': 'chinese:all',
    'progress': {'xp': 999},
    'updatedAt': '2026-12-17T10:00:00Z',
  },
]);

Widget _host(
  InMemoryProgressStorage st,
  MockClient c, {
  String? token = 'tok',
}) => MaterialApp(
  home: MathEntry(
    userId: UserId('stu-1'),
    onExit: () {},
    storage: st,
    sessionToken: () => token,
    dataPlatformBaseUrl: _base,
    httpClient: c,
    loadUnit01Source: () async => '[]',
  ),
);

Future<MathProgress> _local(InMemoryProgressStorage st) =>
    MathProgressRepository(st, userId: UserId('stu-1')).load();

Future<void> _seed(InMemoryProgressStorage st, MathProgress p) =>
    MathProgressRepository(st, userId: UserId('stu-1')).save(p.toLedger());

void main() {
  test('合并：经验取较大值，已发放取并集', () {
    final r = mergeMathProgress(
      const MathProgress(xp: 50, awarded: {'a|1'}),
      ProgressSnapshot(
        unit: 'all',
        progress: {
          'version': 1,
          'xp': 30,
          'awarded': ['b|1'],
        },
        updatedAt: DateTime.utc(2026, 12, 17),
      ),
    );
    expect(r.xp, 50);
    expect(r.awarded, {'a|1', 'b|1'});
  });

  testWidgets('新设备空本地：取回后写入本地并显示服务端进度', (tester) async {
    final log = <http.Request>[];
    final st = InMemoryProgressStorage();
    final c = MockClient((req) async {
      log.add(req);
      if (req.method == 'GET') {
        return http.Response(
          _snap({
            'version': 1,
            'xp': 80,
            'awarded': ['k1|1'],
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });
    await tester.pumpWidget(_host(st, c));
    await tester.pumpAndSettle();
    final gets = log.where((r) => r.method == 'GET').toList();
    expect(gets, hasLength(1));
    expect(gets.single.url.path, '/api/data-platform/progress/snapshots');
    expect(gets.single.headers['Authorization'], 'Bearer tok');
    final p = await _local(st);
    expect(p.xp, 80);
    expect(p.awarded, {'k1|1'});
    expect(find.textContaining('经验 80'), findsOneWidget);
  });

  testWidgets('本地与服务端各有部分进度：合并不丢并上传', (tester) async {
    final log = <http.Request>[];
    final st = InMemoryProgressStorage();
    await _seed(st, const MathProgress(xp: 120, awarded: {'a|1'}));
    final c = MockClient((req) async {
      log.add(req);
      if (req.method == 'GET') {
        return http.Response(
          _snap({
            'version': 1,
            'xp': 60,
            'awarded': ['b|1'],
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });
    await tester.pumpWidget(_host(st, c));
    await tester.pumpAndSettle();
    final p = await _local(st);
    expect(p.xp, 120);
    expect(p.awarded, {'a|1', 'b|1'});
    final posts = log.where((r) => r.method == 'POST').toList();
    expect(posts, isNotEmpty);
    final body = jsonDecode(posts.last.body) as Map;
    expect((body['progress'] as Map)['xp'], 120);
  });

  testWidgets('无令牌不发请求，照常进入', (tester) async {
    final log = <http.Request>[];
    final st = InMemoryProgressStorage();
    final c = MockClient((req) async {
      log.add(req);
      return http.Response('[]', 200);
    });
    await tester.pumpWidget(_host(st, c, token: null));
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    expect(find.byKey(const Key('math-unit01')), findsOneWidget);
  });

  testWidgets('取回失败（500）不阻塞，本地保留', (tester) async {
    final st = InMemoryProgressStorage();
    await _seed(st, const MathProgress(xp: 40, awarded: {'a|1'}));
    final c = MockClient((req) async => http.Response('err', 500));
    await tester.pumpWidget(_host(st, c));
    await tester.pumpAndSettle();
    expect((await _local(st)).xp, 40);
  });
}
