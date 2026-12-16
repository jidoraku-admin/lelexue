import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chemistry/data/server_sync.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// C-IN-10：进度与掌握事件带令牌存到服务端（hub-contract §9）。
const _kp = 'chemistry.g9.v1.u02.k001';
final _user = UserId('u-sync-1');

ChemistryScoring _masteredScoring() {
  final sc = ChemistryScoring(userId: _user);
  for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
    sc.recordAnswer(
      knowledgePointId: _kp,
      level: 1,
      correct: true,
      answeredAt: DateTime.utc(2026, 12, 2, 1),
    );
  }
  return sc;
}

void main() {
  test('带令牌：掌握事件与进度请求头、载荷符合契约', () async {
    final reqs = <http.Request>[];
    final client = MockClient((r) async {
      reqs.add(r);
      return http.Response('{}', 200);
    });
    final sync = ChemistryServerSync(
      userId: _user,
      sessionToken: () => 'tok-1',
      baseUrl: 'https://api.example.com/',
      client: client,
    );
    await sync.sync(_masteredScoring());

    expect(reqs.length, 2);
    expect(reqs[0].url.toString(),
        'https://api.example.com/api/data-platform/mastery/events');
    expect(reqs[0].headers['Authorization'], 'Bearer tok-1');
    expect(reqs[0].headers.containsKey('X-Lelexue-Session-Token'), isFalse);
    final m = jsonDecode(reqs[0].body) as Map<String, Object?>;
    expect(m['userId'], 'u-sync-1');
    expect(m['subject'], 'chemistry');
    expect(m['knowledgePointId'], _kp);
    expect(m['level'], 1);
    expect(m.containsKey('eventId'), isFalse);
    expect(DateTime.parse(m['achievedAt'] as String).isUtc, isTrue);

    expect(reqs[1].url.path, '/api/data-platform/progress/sync');
    expect(reqs[1].headers['Authorization'], 'Bearer tok-1');
    final p = jsonDecode(reqs[1].body) as Map<String, Object?>;
    expect(p['userId'], 'u-sync-1');
    expect(p['unit'], 'chemistry:g9v1u02');
    expect((p['unit'] as String).length, lessThanOrEqualTo(32));
    expect(p['progress'], isA<Map>());
    expect(reqs[1].body, isNot(contains('tok-1')));
  });

  test('无令牌或令牌为 null：不发请求，掌握事件保留', () async {
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      return http.Response('{}', 200);
    });
    final noFn = ChemistryServerSync(
      userId: _user,
      sessionToken: null,
      baseUrl: 'https://api.example.com',
      client: client,
    );
    await noFn.sync(_masteredScoring());
    final nullTok = ChemistryServerSync(
      userId: _user,
      sessionToken: () => null,
      baseUrl: 'https://api.example.com',
      client: client,
    );
    await nullTok.sync(_masteredScoring());
    expect(calls, 0);
    expect(nullTok.pendingMastery, 1);
  });

  test('未配置地址：不发请求', () async {
    var calls = 0;
    final s = ChemistryServerSync(
      userId: _user,
      sessionToken: () => 't',
      baseUrl: '',
      client: MockClient((r) async {
        calls++;
        return http.Response('', 200);
      }),
    );
    await s.sync(_masteredScoring());
    expect(calls, 0);
  });

  test('非 2xx 保留重试；恢复后补发', () async {
    var status = 500;
    final reqs = <String>[];
    final s = ChemistryServerSync(
      userId: _user,
      sessionToken: () => 't',
      baseUrl: 'https://api.example.com',
      client: MockClient((r) async {
        reqs.add(r.url.path);
        return http.Response('', status);
      }),
    );
    final sc = _masteredScoring();
    await s.sync(sc);
    expect(s.pendingMastery, 1);
    expect(reqs.length, 1);
    status = 200;
    await s.sync(sc);
    expect(s.pendingMastery, 0);
    expect(reqs.last, '/api/data-platform/progress/sync');
  });

  test('401：令牌不变不重试，令牌变化后再试', () async {
    var token = 'old';
    var calls = 0;
    final s = ChemistryServerSync(
      userId: _user,
      sessionToken: () => token,
      baseUrl: 'https://api.example.com',
      client: MockClient((r) async {
        calls++;
        return http.Response('', token == 'old' ? 401 : 200);
      }),
    );
    final sc = _masteredScoring();
    await s.sync(sc);
    await s.sync(sc);
    expect(calls, 1);
    token = 'new';
    await s.sync(sc);
    expect(s.pendingMastery, 0);
    expect(calls, greaterThan(1));
  });

  testWidgets('从 entry.dart 进入：已有进度时带令牌上传', (tester) async {
    final storage = InMemoryProgressStorage();
    final key = ProgressKey(
      subject: SubjectCode.chemistry,
      userId: _user,
      scope: 'progress',
    );
    await storage.write(key, jsonEncode(_masteredScoring().toJson()));
    final reqs = <http.Request>[];
    final sync = ChemistryServerSync(
      userId: _user,
      sessionToken: () => 'tok-entry',
      baseUrl: 'https://api.example.com',
      client: MockClient((r) async {
        reqs.add(r);
        return http.Response('{}', 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: _user,
          subject: SubjectCode.chemistry,
          onExit: () {},
          storage: storage,
          sessionToken: () => 'tok-entry',
          serverSync: sync,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(reqs, isNotEmpty);
    expect(reqs.first.url.path, '/api/data-platform/progress/sync');
    expect(reqs.first.headers['Authorization'], 'Bearer tok-entry');
  });

  test('buildSubjectEntry 不传 sessionToken 仍可构建', () {
    expect(
      buildSubjectEntry(
        userId: _user,
        subject: SubjectCode.chemistry,
        onExit: () {},
      ),
      isA<Widget>(),
    );
  });
}
