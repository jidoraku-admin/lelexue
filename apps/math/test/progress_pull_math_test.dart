// MA-47：登录后从服务端取回进度并合并（契约 hub-contract.md 第 10 节）。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _base = 'https://dp.example.com';

MockClient _server(List<http.Request> log, List<Map<String, Object?>> snaps) =>
    MockClient((req) async {
      log.add(req);
      if (req.method == 'GET') return http.Response(jsonEncode(snaps), 200);
      return http.Response('{}', 200);
    });

Map<String, Object?> _snap(
  int xp,
  List<String> awarded, {
  String unit = 'math:all',
}) => {
  'unit': unit,
  'progress': {'version': 1, 'xp': xp, 'awarded': awarded},
  'updatedAt': '2026-12-17T10:00:00Z',
};

Future<void> _enter(
  WidgetTester tester, {
  required ProgressStorage storage,
  required http.Client client,
  String? Function()? token,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MathEntry(
        key: UniqueKey(),
        userId: UserId('stu-1'),
        storage: storage,
        onExit: () {},
        sessionToken: token ?? () => 'tok',
        dataPlatformBaseUrl: _base,
        httpClient: client,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<MathProgress> _local(ProgressStorage s) =>
    MathProgressRepository(s, userId: UserId('stu-1')).load();

void main() {
  testWidgets('新设备空本地：取回后写入本地并显示服务端进度', (tester) async {
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await _enter(
      tester,
      storage: storage,
      client: _server(log, [
        _snap(120, ['a', 'b']),
      ]),
    );
    final gets = log.where((r) => r.method == 'GET').toList();
    expect(gets, hasLength(1));
    expect(gets.single.url.path, '/api/data-platform/progress/snapshots');
    expect(gets.single.headers['Authorization'], 'Bearer tok');
    final p = await _local(storage);
    expect(p.xp, 120);
    expect(p.awarded, {'a', 'b'});
  });

  testWidgets('本地与服务端各有部分：合并不丢，并上传合并结果', (tester) async {
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(
      storage,
      userId: UserId('stu-1'),
    ).save(MathProgress(xp: 300, awarded: {'a', 'c'}).toLedger());
    await _enter(
      tester,
      storage: storage,
      client: _server(log, [
        _snap(100, ['a', 'b']),
      ]),
    );
    final p = await _local(storage);
    expect(p.xp, 300);
    expect(p.awarded, {'a', 'b', 'c'});
    final posts = log.where((r) => r.method == 'POST').toList();
    expect(posts, isNotEmpty);
    final last = (jsonDecode(posts.last.body) as Map)['progress'] as Map;
    expect(last['xp'], 300);
    expect((last['awarded'] as List).toSet(), {'a', 'b', 'c'});
  });

  testWidgets('其他科快照丢弃；无令牌不发请求', (tester) async {
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await _enter(
      tester,
      storage: storage,
      client: _server(log, [
        _snap(999, ['x'], unit: 'physics:all'),
      ]),
    );
    expect((await _local(storage)).xp, 0);

    final log2 = <http.Request>[];
    await _enter(
      tester,
      storage: InMemoryProgressStorage(),
      client: _server(log2, [
        _snap(50, ['a']),
      ]),
      token: () => null,
    );
    expect(log2, isEmpty);
  });

  testWidgets('断网：照常进入，保留本地进度', (tester) async {
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(
      storage,
      userId: UserId('stu-1'),
    ).save(MathProgress(xp: 40, awarded: {'a'}).toLedger());
    await _enter(
      tester,
      storage: storage,
      client: MockClient((_) async => throw Exception('offline')),
    );
    expect(find.byType(MathEntry), findsOneWidget);
    expect((await _local(storage)).xp, 40);
  });
}
