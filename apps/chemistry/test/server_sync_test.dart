import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chemistry/data/server_sync.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'support/unlocked_storage.dart';
import 'unit1_fixture.dart';

// C-IN-10：按 S-49-a 契约（hub-contract.md §9）上传进度与掌握事件。
const _kp = 'chemistry.g9.v1.u02.k001';

ChemistryScoring _scoringWithMastery() {
  final s = ChemistryScoring(userId: UserId('u1'));
  for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
    s.recordAnswer(
      knowledgePointId: _kp,
      level: 1,
      correct: true,
      answeredAt: DateTime.utc(2026, 12, 17, 1),
    );
  }
  return s;
}

void main() {
  test('带令牌：请求头与载荷符合契约', () async {
    final reqs = <http.Request>[];
    final client = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', 200);
    });
    final sync = ChemistryServerSync(
      userId: 'u1',
      sessionToken: () => 'tok-1',
      baseUrl: 'https://dp.example.com/',
      client: client,
    );
    await sync.notifyChanged(_scoringWithMastery());

    expect(reqs.length, 2);
    final ev = reqs[0];
    expect(ev.url.toString(), 'https://dp.example.com$masteryEventsPath');
    expect(ev.headers['authorization'], 'Bearer tok-1');
    final evBody = jsonDecode(ev.body) as Map<String, Object?>;
    expect(evBody['userId'], 'u1');
    expect(evBody['subject'], 'chemistry');
    expect(evBody['knowledgePointId'], _kp);
    expect(evBody['level'], 1);
    expect(evBody['achievedAt'], '2026-12-17T01:00:00.000Z');
    expect(evBody.containsKey('eventId'), isFalse);

    final pg = reqs[1];
    expect(pg.url.path, progressSyncPath);
    expect(pg.headers['authorization'], 'Bearer tok-1');
    final pgBody = jsonDecode(pg.body) as Map<String, Object?>;
    expect(pgBody['userId'], 'u1');
    expect(pgBody['unit'], chemistryProgressUnit);
    expect(chemistryProgressUnit.length <= 32, isTrue);
    expect(chemistryProgressUnit.startsWith('chemistry:'), isTrue);
    expect((pgBody['progress']! as Map)['version'], 1);
    expect(reqs.any((r) => r.body.contains('tok-1')), isFalse);
  });

  test('无令牌或无地址：不发请求', () async {
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      return http.Response('{}', 200);
    });
    final noToken = ChemistryServerSync(
      userId: 'u1',
      sessionToken: null,
      baseUrl: 'https://dp.example.com',
      client: client,
    );
    await noToken.notifyChanged(_scoringWithMastery());
    final nullToken = ChemistryServerSync(
      userId: 'u1',
      sessionToken: () => null,
      baseUrl: 'https://dp.example.com',
      client: client,
    );
    await nullToken.notifyChanged(_scoringWithMastery());
    final noUrl = ChemistryServerSync(
      userId: 'u1',
      sessionToken: () => 'tok',
      baseUrl: '',
      client: client,
    );
    await noUrl.notifyChanged(_scoringWithMastery());
    expect(calls, 0);
  });

  test('非 2xx 保留重试，恢复后补发且不丢事件', () async {
    var status = 500;
    final reqs = <http.Request>[];
    final client = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', status);
    });
    final sync = ChemistryServerSync(
      userId: 'u1',
      sessionToken: () => 'tok',
      baseUrl: 'https://dp.example.com',
      client: client,
    );
    await sync.notifyChanged(_scoringWithMastery());
    expect(reqs.length, 2);
    status = 200;
    await sync.flush();
    expect(reqs.length, 4);
    expect(reqs[2].url.path, masteryEventsPath);
    expect(reqs[3].url.path, progressSyncPath);
    await sync.flush();
    expect(reqs.length, 4);
  });

  test('401 令牌不变时不重试，令牌变化后再试', () async {
    var token = 'old';
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      return http.Response('{}', token == 'old' ? 401 : 200);
    });
    final sync = ChemistryServerSync(
      userId: 'u1',
      sessionToken: () => token,
      baseUrl: 'https://dp.example.com',
      client: client,
    );
    await sync.notifyChanged(_scoringWithMastery());
    await sync.flush();
    expect(calls, 1);
    token = 'new';
    await sync.flush();
    expect(calls, 3);
  });

  testWidgets('从 entry.dart 进入并作答会带令牌上传', (tester) async {
    final storage = await unlockedStorage(UserId('test-user'));
    final reqs = <http.Request>[];
    final client = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', 200);
    });
    final questions = loadE2Fixture();
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('test-user'),
          storage: storage,
          subject: SubjectCode.chemistry,
          onExit: () {},
          sessionToken: () => 'tok-entry',
          serverSync: ChemistryServerSync(
            userId: 'test-user',
            sessionToken: () => 'tok-entry',
            baseUrl: 'https://dp.example.com',
            client: client,
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    await findInEntry(tester, find.text('实验 · 过氧化氢制氧'));
    await tester.tap(find.text('实验 · 过氧化氢制氧'));
    await tester.pump();
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    await tester.pumpAndSettle();
    final q = questions.first;
    await tester.tap(find.text(q.options[q.answerIndex]));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    expect(reqs, isNotEmpty);
    expect(reqs.last.url.path, progressSyncPath);
    expect(reqs.last.headers['authorization'], 'Bearer tok-entry');
  });
}
