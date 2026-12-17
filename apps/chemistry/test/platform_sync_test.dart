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

// C-IN-10：令牌、掌握事件与进度上传（hub-contract.md §9）。
const _kp = 'chemistry.g9.v1.u02.k001';
final _base = Uri.parse('https://dp.example.test');

class _Rec {
  final List<http.Request> reqs = [];
  int status = 200;
  MockClient client() => MockClient((r) async {
    reqs.add(r);
    return http.Response('{}', status);
  });
}

void _master(ChemistryScoring sc) {
  for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
    sc.recordAnswer(
      knowledgePointId: _kp,
      level: 1,
      correct: true,
      answeredAt: DateTime.utc(2026, 12, 17, 1),
    );
  }
}

void main() {
  final alice = UserId('u-sync-a');

  test('带令牌：掌握事件与进度请求头、载荷符合契约', () async {
    final rec = _Rec();
    String? tok = 'tok-1';
    final sync = ChemistryPlatformSync(
      userId: alice,
      baseUrl: _base,
      sessionToken: () => tok,
      client: rec.client(),
    );
    final sc = ChemistryScoring(userId: alice);
    _master(sc);
    await sync.onProgressChanged(sc);

    final m = rec.reqs.firstWhere((r) => r.url.path == masteryEventsPath);
    expect(m.headers['authorization'], 'Bearer tok-1');
    expect(m.headers.containsKey('X-Lelexue-Session-Token'), isFalse);
    final mb = jsonDecode(m.body) as Map;
    expect(mb['userId'], 'u-sync-a');
    expect(mb['subject'], 'chemistry');
    expect(mb['knowledgePointId'], _kp);
    expect(mb['level'], 1);
    expect(mb.containsKey('eventId'), isFalse);

    final p = rec.reqs.firstWhere((r) => r.url.path == progressSyncPath);
    expect(p.headers['authorization'], 'Bearer tok-1');
    final pb = jsonDecode(p.body) as Map;
    expect(pb['userId'], 'u-sync-a');
    expect(pb['unit'], 'chemistry:u02');
    expect((pb['unit'] as String).length <= 32, isTrue);
    expect((pb['progress'] as Map)['version'], 1);
    expect(sync.pendingMastery, 0);
    expect(sync.pendingProgressUnits, 0);
    tok = null;
  });

  test('无令牌：不发请求，登录后补发', () async {
    final rec = _Rec();
    String? tok;
    final sync = ChemistryPlatformSync(
      userId: alice,
      baseUrl: _base,
      sessionToken: () => tok,
      client: rec.client(),
    );
    final sc = ChemistryScoring(userId: alice);
    _master(sc);
    await sync.onProgressChanged(sc);
    expect(rec.reqs, isEmpty);
    expect(sync.pendingMastery, 1);
    tok = 'tok-2';
    await sync.flush();
    expect(rec.reqs, isNotEmpty);
    expect(rec.reqs.first.headers['authorization'], 'Bearer tok-2');
  });

  test('非 2xx 保留重试；401 令牌不变不再试', () async {
    final rec = _Rec()..status = 500;
    final sync = ChemistryPlatformSync(
      userId: alice,
      baseUrl: _base,
      sessionToken: () => 't',
      client: rec.client(),
    );
    final sc = ChemistryScoring(userId: alice);
    _master(sc);
    await sync.onProgressChanged(sc);
    expect(sync.pendingMastery, 1);
    rec.status = 200;
    await sync.flush();
    expect(sync.pendingMastery, 0);
    expect(sync.pendingProgressUnits, 0);

    final rec401 = _Rec()..status = 401;
    final s2 = ChemistryPlatformSync(
      userId: alice,
      baseUrl: _base,
      sessionToken: () => 't',
      client: rec401.client(),
    );
    _master(sc);
    await s2.onProgressChanged(sc);
    final n = rec401.reqs.length;
    await s2.flush();
    expect(rec401.reqs.length, n);
  });

  test('进度按单元拆分，unit 带 chemistry 前缀', () {
    final sc = ChemistryScoring(userId: alice);
    _master(sc);
    sc.recordAnswer(
      knowledgePointId: 'chemistry.g9.v1.u01.k001',
      level: 1,
      correct: true,
      answeredAt: DateTime.utc(2026, 12, 17),
    );
    final parts = splitProgressByUnit(sc.toJson());
    expect(parts.keys.toSet(), {1, 2});
    expect(chemistryProgressUnit(1), 'chemistry:u01');
  });

  test('地址校验', () {
    expect(parseDataPlatformBaseUrl(''), isNull);
    expect(parseDataPlatformBaseUrl('ftp://x'), isNull);
    expect(parseDataPlatformBaseUrl('https://a.b'), isNotNull);
  });

  Future<void> pumpEntry(
    WidgetTester tester, {
    String? Function()? token,
    required _Rec rec,
  }) async {
    final storage = InMemoryProgressStorage();
    final seed = ChemistryScoring(userId: alice);
    _master(seed);
    await storage.write(
      ProgressKey(
        subject: SubjectCode.chemistry,
        userId: alice,
        scope: 'progress',
      ),
      jsonEncode(seed.toJson()),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: alice,
          subject: SubjectCode.chemistry,
          onExit: () {},
          storage: storage,
          sessionToken: token,
          dataPlatformBaseUrl: 'https://dp.example.test',
          httpClient: rec.client(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('从 entry.dart 进入：传令牌即上传已有进度；不传不发', (tester) async {
    final withTok = _Rec();
    await pumpEntry(tester, token: () => 'tok-e', rec: withTok);
    expect(withTok.reqs, isNotEmpty);
    expect(withTok.reqs.first.url.path, progressSyncPath);
    expect(withTok.reqs.first.headers['authorization'], 'Bearer tok-e');
    expect(
      (jsonDecode(withTok.reqs.first.body) as Map)['unit'],
      'chemistry:u02',
    );

    final noTok = _Rec();
    await pumpEntry(tester, rec: noTok);
    expect(noTok.reqs, isEmpty);
  });

  // C-IN-16：进度取回（hub-contract.md §10）。
  String snapshotsJson(Map<String, Object?> progress) => jsonEncode([
    {
      'unit': 'chemistry:u02',
      'progress': progress,
      'updatedAt': '2026-12-17T02:00:00Z',
    },
    // 其他科快照一律丢弃。
    {
      'unit': 'math:u01',
      'progress': {'version': 1},
      'updatedAt': '2026-12-17T02:00:00Z',
    },
  ]);

  MockClient serverWith(
    String body,
    List<http.Request> log, {
    int status = 200,
  }) => MockClient((r) async {
    log.add(r);
    if (r.method == 'GET') return http.Response(body, status);
    return http.Response('{}', 200);
  });

  Future<void> pumpPull(
    WidgetTester tester, {
    required InMemoryProgressStorage storage,
    required http.Client client,
    String? Function()? token,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: alice,
          subject: SubjectCode.chemistry,
          onExit: () {},
          storage: storage,
          sessionToken: token,
          dataPlatformBaseUrl: 'https://dp.example.test',
          httpClient: client,
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  ProgressKey key() => ProgressKey(
    subject: SubjectCode.chemistry,
    userId: alice,
    scope: 'progress',
  );

  testWidgets('新设备空本地：从 entry.dart 进入后取回服务端进度', (tester) async {
    final seed = ChemistryScoring(userId: alice);
    _master(seed);
    final log = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await pumpPull(
      tester,
      storage: storage,
      client: serverWith(snapshotsJson(seed.toJson()), log),
      token: () => 'tok-pull',
    );
    final get = log.firstWhere((r) => r.method == 'GET');
    expect(get.url.path, '/api/data-platform/progress/snapshots');
    expect(get.headers['authorization'], 'Bearer tok-pull');
    final saved = jsonDecode((await storage.read(key()))!) as Map;
    expect((saved['mastered'] as List).length, 1);
    expect(((saved['mastered'] as List).first as Map)['kp'], _kp);
  });

  testWidgets('本地与服务端各有部分进度：合并不丢', (tester) async {
    const kp2 = 'chemistry.g9.v1.u03.k001';
    final remote = ChemistryScoring(userId: alice);
    _master(remote);
    final local = ChemistryScoring(userId: alice);
    for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
      local.recordAnswer(
        knowledgePointId: kp2,
        level: 1,
        correct: true,
        answeredAt: DateTime.utc(2026, 12, 17, 1),
      );
    }
    final storage = InMemoryProgressStorage();
    await storage.write(key(), jsonEncode(local.toJson()));
    final log = <http.Request>[];
    await pumpPull(
      tester,
      storage: storage,
      client: serverWith(snapshotsJson(remote.toJson()), log),
      token: () => 'tok-m',
    );
    final saved = jsonDecode((await storage.read(key()))!) as Map;
    final kps = {for (final m in saved['mastered'] as List) (m as Map)['kp']};
    expect(kps, {_kp, kp2});
    expect(
      log.any((r) => r.method == 'POST' && r.url.path == progressSyncPath),
      isTrue,
    );
  });

  testWidgets('无令牌不发请求；401 不影响进入', (tester) async {
    final log = <http.Request>[];
    await pumpPull(
      tester,
      storage: InMemoryProgressStorage(),
      client: serverWith('[]', log),
    );
    expect(log, isEmpty);

    final log2 = <http.Request>[];
    final storage = InMemoryProgressStorage();
    await pumpPull(
      tester,
      storage: storage,
      client: serverWith('', log2, status: 401),
      token: () => 'bad',
    );
    expect(log2.where((r) => r.method == 'GET'), hasLength(1));
    expect(await storage.read(key()), isNull);
  });

  test('mergeChemistryRemote：同知识点取较大尝试数、较早达成、并集', () {
    Map<String, Object?> snap(int attempts, String at, String id) => {
      'version': 1,
      'tallies': [
        {'kp': _kp, 'level': 1, 'attempts': attempts, 'correct': attempts},
      ],
      'mastered': <Object?>[],
      'twoStarAt': {_kp: at},
      'reviewPassed': <Object?>[],
      'level2QuestionIds': {
        _kp: [id],
      },
    };
    final m = mergeChemistryRemote(snap(3, '2026-12-17T01:00:00.000Z', 'b'), [
      snap(5, '2026-12-17T03:00:00.000Z', 'a'),
    ]);
    expect(((m['tallies']! as List).single as Map)['attempts'], 5);
    expect((m['twoStarAt']! as Map)[_kp], '2026-12-17T01:00:00.000Z');
    expect(((m['level2QuestionIds']! as Map)[_kp] as List).toSet(), {'a', 'b'});
  });
}
