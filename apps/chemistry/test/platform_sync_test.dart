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
    final up = withTok.reqs.firstWhere((r) => r.method == 'POST');
    expect(up.url.path, progressSyncPath);
    expect(up.headers['authorization'], 'Bearer tok-e');
    expect(
      (jsonDecode(up.body) as Map)['unit'],
      'chemistry:u02',
    );

    final noTok = _Rec();
    await pumpEntry(tester, rec: noTok);
    expect(noTok.reqs, isEmpty);
  });
}
