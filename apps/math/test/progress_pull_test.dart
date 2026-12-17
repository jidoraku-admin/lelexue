// MA-47：登录后从服务端取回数学进度并合并（契约 hub-contract.md §10）。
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

String _snapshots(int xp, List<String> awarded, {String unit = 'math:all'}) =>
    jsonEncode([
      {
        'unit': unit,
        'progress': {'version': 1, 'xp': xp, 'awarded': awarded},
        'updatedAt': '2026-12-17T08:00:00Z',
      },
      // 其他科快照必须被丢弃。
      {
        'unit': 'chinese:all',
        'progress': {'xp': 999},
        'updatedAt': '2026-12-17T08:00:00Z',
      },
    ]);

MockClient _server(List<http.Request> log, String snaps, {int status = 200}) =>
    MockClient((req) async {
      log.add(req);
      if (req.method == 'GET') return http.Response(snaps, status);
      return http.Response('{}', 200);
    });

Future<void> _enter(
  WidgetTester tester, {
  required InMemoryProgressStorage storage,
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
        sessionToken: token,
        dataPlatformBaseUrl: _base,
        httpClient: client,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<MathProgress> _local(InMemoryProgressStorage s) =>
    MathProgressRepository(s, userId: UserId('stu-1')).load();

void main() {
  testWidgets('新设备空本地：取回后显示服务端进度并写入本地', (tester) async {
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await _enter(
      tester,
      storage: storage,
      client: _server(log, _snapshots(120, ['a', 'b'])),
      token: () => 'tok-1',
    );
    final get = log.firstWhere((r) => r.method == 'GET');
    expect(get.url.toString(), '$_base/api/data-platform/progress/snapshots');
    expect(get.headers['Authorization'], 'Bearer tok-1');
    expect(find.textContaining('经验 120'), findsOneWidget);
    final p = await _local(storage);
    expect(p.xp, 120);
    expect(p.awarded, {'a', 'b'});
    // 合并结果与服务端相同，不再上传。
    expect(log.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('本地与服务端各有部分进度：合并不丢，并上传一次', (tester) async {
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(storage, userId: UserId('stu-1')).save(
      const MathProgress(xp: 200, awarded: {'x', 'a'}).toLedger(),
    );
    await _enter(
      tester,
      storage: storage,
      client: _server(log, _snapshots(120, ['a', 'b'])),
      token: () => 'tok-1',
    );
    final p = await _local(storage);
    expect(p.xp, 200);
    expect(p.awarded, {'a', 'b', 'x'});
    final posts = log.where((r) => r.method == 'POST').toList();
    expect(posts, isNotEmpty);
    final body = jsonDecode(posts.last.body) as Map;
    expect((body['progress'] as Map)['awarded'], ['a', 'b', 'x']);
  });

  testWidgets('无令牌不发请求，本地进度照常显示', (tester) async {
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(storage, userId: UserId('stu-1')).save(
      const MathProgress(xp: 30, awarded: {'a'}).toLedger(),
    );
    await _enter(
      tester,
      storage: storage,
      client: _server(log, _snapshots(500, ['z'])),
      token: () => null,
    );
    expect(log, isEmpty);
    expect(find.textContaining('经验 30'), findsOneWidget);
  });

  testWidgets('服务端出错：不阻塞进入，保留本地', (tester) async {
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(storage, userId: UserId('stu-1')).save(
      const MathProgress(xp: 30, awarded: {'a'}).toLedger(),
    );
    await _enter(
      tester,
      storage: storage,
      client: _server(log, 'oops', status: 500),
      token: () => 'tok-1',
    );
    expect(find.textContaining('经验 30'), findsOneWidget);
    expect((await _local(storage)).xp, 30);
  });

  testWidgets('buildSubjectEntry 进入会取回（entry.dart 可达）', (tester) async {
    // buildSubjectEntry 使用共通持有者的存储与环境地址；此处验证入口接线存在。
    final w = buildSubjectEntry(
      userId: UserId('stu-1'),
      subject: SubjectCode.math,
      onExit: () {},
      sessionToken: () => 'tok-1',
    );
    expect(w, isA<MathCatalogGate>());
    expect((w as MathCatalogGate).child, isA<MathEntry>());
    expect((w.child as MathEntry).sessionToken, isNotNull);
  });
}
