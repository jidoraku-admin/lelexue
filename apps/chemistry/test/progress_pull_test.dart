import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chemistry/data/platform_sync.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// C-IN-16：登录后从服务端取回进度（hub-contract.md 第 10 节）。
const _kp2 = 'chemistry.g9.v1.u02.k001';
const _kp3 = 'chemistry.g9.v1.u03.k001';

ChemistryScoring _masterKp(UserId u, String kp) {
  final sc = ChemistryScoring(userId: u);
  for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
    sc.recordAnswer(
      knowledgePointId: kp,
      level: 1,
      correct: true,
      answeredAt: DateTime.utc(2026, 12, 17, 1),
    );
  }
  return sc;
}

class _Server {
  _Server(this.body, {this.status = 200});
  final String body;
  int status;
  final List<http.Request> reqs = [];
  MockClient client() => MockClient((r) async {
    reqs.add(r);
    return r.method == 'GET'
        ? http.Response(body, status)
        : http.Response('{}', 200);
  });
  Iterable<http.Request> get gets => reqs.where((r) => r.method == 'GET');
}

String _snapshots(ChemistryScoring sc, String unit) => jsonEncode([
  {
    'unit': 'chemistry:$unit',
    'progress': sc.toJson(),
    'updatedAt': '2026-12-17T02:00:00Z',
  },
  {
    'unit': 'math:u01',
    'progress': {'x': 1},
    'updatedAt': '2026-12-17T02:00:00Z',
  },
]);

void main() {
  final alice = UserId('u-pull-a');
  final key = ProgressKey(
    subject: SubjectCode.chemistry,
    userId: alice,
    scope: 'progress',
  );

  Future<void> pumpEntry(
    WidgetTester tester,
    ProgressStorage storage,
    _Server srv, {
    String? Function()? token,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: alice,
          subject: SubjectCode.chemistry,
          onExit: () {},
          storage: storage,
          sessionToken: token,
          dataPlatformBaseUrl: 'https://dp.example.test',
          httpClient: srv.client(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('新设备空本地：进入后取回并显示服务端进度', (tester) async {
    final storage = InMemoryProgressStorage();
    final srv = _Server(_snapshots(_masterKp(alice, _kp2), 'u02'));
    await pumpEntry(tester, storage, srv, token: () => 'tok-1');
    expect(srv.gets, hasLength(1));
    expect(srv.gets.first.url.path, '/api/data-platform/progress/snapshots');
    expect(srv.gets.first.headers['authorization'], 'Bearer tok-1');
    final saved = jsonDecode((await storage.read(key))!) as Map;
    expect((saved['mastered'] as List).single['kp'], _kp2);
    await tester.tap(find.text('学习进度'));
    await tester.pumpAndSettle();
    expect(find.text('1★ 识别：已掌握'), findsOneWidget);
  });

  testWidgets('无令牌：不发取回请求，本地进度保持', (tester) async {
    final storage = InMemoryProgressStorage();
    await storage.write(key, jsonEncode(_masterKp(alice, _kp2).toJson()));
    final srv = _Server('[]');
    await pumpEntry(tester, storage, srv);
    expect(srv.reqs, isEmpty);
    await tester.tap(find.text('学习进度'));
    await tester.pumpAndSettle();
    expect(find.text('1★ 识别：已掌握'), findsOneWidget);
  });

  testWidgets('服务端错误：照常进入，本地不丢', (tester) async {
    final storage = InMemoryProgressStorage();
    await storage.write(key, jsonEncode(_masterKp(alice, _kp2).toJson()));
    final srv = _Server('oops', status: 500);
    await pumpEntry(tester, storage, srv, token: () => 'tok-1');
    expect(srv.gets, hasLength(1));
    final saved = jsonDecode((await storage.read(key))!) as Map;
    expect(saved['mastered'] as List, hasLength(1));
  });

  test('合并：本地与服务端各有部分进度，并集不丢；计数取较大值', () {
    final local = _masterKp(alice, _kp2).toJson();
    final remote = _masterKp(alice, _kp3).toJson();
    final merged = mergeChemistryProgress(local, [remote]);
    final kps = [for (final m in merged['mastered']! as List) (m as Map)['kp']];
    expect(kps, unorderedEquals([_kp2, _kp3]));
    final sc = ChemistryScoring(userId: alice)..restore(merged);
    expect(sc.toJson()['tallies'], hasLength(2));

    final more = _masterKp(alice, _kp2)
      ..recordAnswer(
        knowledgePointId: _kp2,
        level: 2,
        correct: true,
        answeredAt: DateTime.utc(2026, 12, 17, 3),
      );
    final again = mergeChemistryProgress(more.toJson(), [local]);
    final t = (again['tallies']! as List).cast<Map>();
    expect(
      t.where((e) => e['level'] == 1).single['attempts'],
      ChemistryScoring.minAttempts,
    );
    expect(t.any((e) => e['level'] == 2), isTrue);
  });

  test('合并：服务端内容损坏时原样返回本地', () {
    final local = _masterKp(alice, _kp2).toJson();
    final merged = mergeChemistryProgress(local, [
      {'tallies': 'bad'},
    ]);
    expect(merged, same(local));
  });
}
