import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/ui_kit.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

/// 模拟数据平台：按令牌对应的用户保存快照 (userId, unit) → progress，规则同后台（unit ≤32、progress ≤8192 字节）。
class FakeServer {
  final Map<String, Map<String, ({Map<String, Object?> progress, String at})>> data = {};
  final Map<String, String> tokens = {'tA': 'userA', 'tB': 'userB'};
  bool offline = false;
  int status = 0; // 非 0：强制返回该状态码
  int calls = 0;
  int clock = 0;
  final List<String> bodies = [];

  Future<({int status, String body})> call(String method, Uri uri, Map<String, String> h, String? body) async {
    calls++;
    if (offline) throw Exception('offline');
    final token = (h['Authorization'] ?? '').replaceFirst('Bearer ', '');
    final user = tokens[token];
    if (user == null) return (status: 401, body: '');
    if (status != 0) return (status: status, body: '');
    if (method == 'POST') {
      bodies.add(body!);
      final j = jsonDecode(body) as Map<String, dynamic>;
      if (j['userId'] != user) return (status: 403, body: '');
      if ((j['unit'] as String).length > 32) return (status: 400, body: '');
      if (utf8.encode(jsonEncode(j['progress'])).length > 8192) return (status: 400, body: '');
      (data[user] ??= {})[j['unit'] as String] = (progress: Map<String, Object?>.from(j['progress'] as Map), at: '2026-12-31T00:00:${(clock++).toString().padLeft(2, '0')}Z');
      return (status: 200, body: '{}');
    }
    return (
      status: 200,
      body: jsonEncode([
        for (final e in (data[user] ?? {}).entries) {'unit': e.key, 'progress': e.value.progress, 'updatedAt': e.value.at},
        {'unit': 'math:all', 'progress': {'xp': 5}, 'updatedAt': '2026-12-31T00:00:00Z'}, // 学习进度，必须被忽略
      ]),
    );
  }
}

ExamAttempt _attempt(String t, int score, {Map<String, List<int>>? kp, List<String> q = const ['q1', 'q2']}) => ExamAttempt(
      seed: 42,
      takenAt: t,
      score: score,
      questionIds: q,
      kp: kp ?? {'k1': [1, 2, 0], 'k2': [2, 2, 1]},
    );

class Device {
  Device(this.server, this.user, this.token, {this.nowAt = '2026-12-31T01:00:00Z'}) {
    sync = ExamSync(
      storage: storage,
      subject: SubjectCode.math,
      userId: UserId(user),
      bookId: 'pep-g3a',
      baseUrl: Uri.parse('https://api.test'),
      http: server.call,
      tokenOf: () => token,
      nowIso: () => nowAt,
    );
  }
  final FakeServer server;
  final String user;
  String? token;
  String nowAt;
  final storage = InMemoryProgressStorage();
  late final ExamSync sync;
  ExamHistoryStore get hist => ExamHistoryStore(storage: storage, subject: SubjectCode.math, userId: UserId(user), bookId: 'pep-g3a');
  WeakPointStore get weak => WeakPointStore(storage: storage, subject: SubjectCode.math, userId: UserId(user), bookId: 'pep-g3a');

  Future<void> take(ExamScope s, ExamAttempt a, {Map<String, String> weakNow = const {}}) async {
    await hist.saveAttempt(s, a);
    await weak.replaceAll(weakNow);
    nowAt = a.takenAt;
    await sync.afterSubmit(s);
  }
}

void main() {
  gateTests();
  const u1 = ExamScope.unit;
  test('换设备取回：新设备拿到成绩和还需再练的点', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', 'tA');
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 80), weakNow: {'k1': 'exam'});
    await a.take(const ExamScope.final_(), _attempt('2026-12-30T11:00:00Z', 70), weakNow: {'k1': 'exam'});
    final b = Device(srv, 'userA', 'tA');
    expect(await b.sync.pull(), ExamSyncStatus.ok);
    final h = await b.hist.load(u1('u01'));
    expect(h.latest!.score, 80);
    expect(h.latest!.kp['k1'], [1, 2, 0]);
    expect(h.latest!.questionIds, ['q1', 'q2']);
    expect(h.latest!.seed, 0, reason: '随机种子不上传');
    expect((await b.hist.load(const ExamScope.final_())).latest!.score, 70);
    expect(await b.weak.all(), {'k1'});
  });

  test('两个学生不串：B 的令牌取不到 A 的成绩，A 的数据也不被 B 覆盖', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', 'tA');
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 80), weakNow: {'k1': 'exam'});
    final b = Device(srv, 'userB', 'tB');
    await b.sync.pull();
    expect((await b.hist.load(u1('u01'))).attempts, isEmpty);
    expect(await b.weak.all(), isEmpty);
    await b.take(u1('u01'), _attempt('2026-12-30T12:00:00Z', 30), weakNow: {'k2': 'exam'});
    final a2 = Device(srv, 'userA', 'tA');
    await a2.sync.pull();
    expect((await a2.hist.load(u1('u01'))).latest!.score, 80);
    expect(await a2.weak.all(), {'k1'});
  });

  test('断网先存本机再补传', () async {
    final srv = FakeServer()..offline = true;
    final a = Device(srv, 'userA', 'tA');
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 90));
    expect((await a.hist.load(u1('u01'))).latest!.score, 90, reason: '本机已存');
    expect(srv.data, isEmpty);
    srv.offline = false;
    expect(await a.sync.flush(), ExamSyncStatus.ok);
    expect(srv.data['userA']!.keys, contains('math-exam:u01'));
    final calls = srv.calls;
    await a.sync.flush();
    expect(srv.calls, calls, reason: '补传成功后不再重复发');
  });

  test('没令牌或没配服务地址不发请求；401 不重试直到令牌变化', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', null);
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 90));
    expect(srv.calls, 0);
    a.token = 'bad';
    expect(await a.sync.flush(), ExamSyncStatus.unauthorized);
    final calls = srv.calls;
    expect(await a.sync.flush(), ExamSyncStatus.unauthorized);
    expect(srv.calls, calls, reason: '同一失效令牌不重试');
    a.token = 'tA';
    expect(await a.sync.flush(), ExamSyncStatus.ok);
    expect(srv.data['userA'], isNotNull);
  });

  test('400/403 不无限重试', () async {
    final srv = FakeServer()..status = 403;
    final a = Device(srv, 'userA', 'tA');
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 90));
    final calls = srv.calls;
    await a.sync.flush();
    expect(srv.calls, calls);
  });

  test('上传内容：不含作答、草稿、种子、身份；只带最近 2 次，仅最近一次带题号；不超 8 KB', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', 'tA');
    await a.hist.saveDraft(u1('u01'), const ExamDraft(seed: 777, answers: {'q1': ['A']}));
    final big = {for (var i = 0; i < 120; i++) 'kp.long.id.number.$i': [1, 2, 0]};
    for (var i = 1; i <= 4; i++) {
      await a.take(u1('u01'), _attempt('2026-12-30T1$i:00:00Z', 50 + i, kp: big, q: [for (var j = 0; j < 40; j++) 'u01.e$j']));
    }
    final body = srv.bodies.where((b) => b.contains('math-exam:u01')).last;
    expect(body, isNot(contains('777')));
    expect(body, isNot(contains('"answers"')));
    expect(body, isNot(contains('"seed"')));
    final j = jsonDecode(body) as Map<String, dynamic>;
    final p = j['progress'] as Map<String, dynamic>;
    final atts = p['attempts'] as List;
    expect(atts.length, lessThanOrEqualTo(2));
    expect((atts.last as Map)['s'], 54);
    if (atts.length == 2) expect((atts.first as Map).containsKey('q'), isFalse);
    expect(utf8.encode(jsonEncode(p)).length, lessThanOrEqualTo(8192));
    expect(j.keys.toSet(), {'userId', 'unit', 'progress'});
    expect(j['unit'].toString().length, lessThanOrEqualTo(32));
  });

  test('成绩合并：两台设备各考一次，取回后都有两次，不丢', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', 'tA');
    final b = Device(srv, 'userA', 'tA');
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 60));
    await b.take(u1('u01'), _attempt('2026-12-30T11:00:00Z', 90)); // 没先取回就上传，覆盖服务端
    await a.sync.pull(); // A 取回后合并并回传
    await b.sync.pull();
    for (final d in [a, b]) {
      final h = await d.hist.load(u1('u01'));
      expect([for (final x in h.attempts) x.score], [60, 90]);
    }
    final c = Device(srv, 'userA', 'tA');
    await c.sync.pull();
    expect([for (final x in (await c.hist.load(u1('u01'))).attempts) x.score], [60, 90]);
  });

  test('薄弱点：较新的一份为准，练会的点不会被旧设备带回来', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', 'tA', nowAt: '2026-12-30T10:00:00Z');
    final b = Device(srv, 'userA', 'tA');
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 60), weakNow: {'k1': 'exam', 'k2': 'exam'});
    await b.sync.pull();
    expect(await b.weak.all(), {'k1', 'k2'});
    // B 上练会 k1（更晚）
    await b.weak.clear(['k1']);
    b.nowAt = '2026-12-30T12:00:00Z';
    await b.sync.weakChanged();
    // A 取回：k1 不再回来
    await a.sync.pull();
    expect(await a.weak.all(), {'k2'});
    // 再从 A 拉一遍 B，也不变
    await b.sync.pull();
    expect(await b.weak.all(), {'k2'});
  });

  test('薄弱点：本机从没同步过但有练习标记，取回时并集不丢', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', 'tA');
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 60), weakNow: {'k1': 'exam'});
    final b = Device(srv, 'userA', 'tA');
    await b.weak.markPractice(['k9']);
    await b.sync.pull();
    expect(await b.weak.all(), {'k1', 'k9'});
    final c = Device(srv, 'userA', 'tA');
    await c.sync.pull();
    expect(await c.weak.all(), {'k1', 'k9'}, reason: '合并后回传');
  });

  test('别的册的快照不并入；学习进度快照被忽略；异常内容不崩', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', 'tA');
    srv.data['userA'] = {
      'math-exam:u01': (progress: {'v': 1, 'book': 'other-g4a', 'attempts': []}, at: '2026-12-31T00:00:00Z'),
      'math-exam:u02': (progress: {'garbage': true}, at: '2026-12-31T00:00:00Z'),
      'math-exam:weak': (progress: {'v': 1, 'book': 'pep-g3a', 'at': 1, 'w': 5}, at: '2026-12-31T00:00:00Z'),
    };
    expect(await a.sync.pull(), ExamSyncStatus.ok);
    expect((await a.hist.load(u1('u01'))).attempts, isEmpty);
    expect(await a.weak.all(), isEmpty);
  });

  test('服务端返回非数组、断网：pull 不抛，本机数据不动', () async {
    final srv = FakeServer();
    final a = Device(srv, 'userA', 'tA');
    await a.take(u1('u01'), _attempt('2026-12-30T10:00:00Z', 60));
    srv.offline = true;
    expect(await a.sync.pull(), ExamSyncStatus.failed);
    expect((await a.hist.load(u1('u01'))).latest!.score, 60);
  });

  test('各科 unit 名都不超 32 字符，且不会被五科学习进度取回当成自己的', () {
    for (final s in SubjectCode.values) {
      for (final code in ['u01', 'u12', 'mid', 'fin', 'weak']) {
        final unit = examSyncUnit(s, code);
        expect(unit.length, lessThanOrEqualTo(32));
        expect(unit.startsWith('${s.wireName}:'), isFalse);
      }
    }
  });
}

const _flowSpec = ExamSpec(
  editionId: 't', volume: 'a', midtermUnitIds: ['u01'],
  units: [
    ExamUnit(unitId: 'u01', title: '一', points: [
      ExamKnowledgePoint(kpId: 'k1', name: '毫米', lessonId: 'l1'),
      ExamKnowledgePoint(kpId: 'k2', name: '分米', lessonId: 'l2'),
    ]),
  ],
  defaults: ExamDefaults(unitCount: 4),
);

void gateTests() {
  testWidgets('整场流程接上同步：进入先取回，交卷后上传；换设备进入就拿到', (t) async {
    t.view.physicalSize = const Size(390, 1200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final srv = FakeServer();
    final bank = [
      for (final k in ['k1', 'k2'])
        for (var i = 0; i < 6; i++)
          ExamQuestion(id: '$k.$i', kpId: k, unitId: 'u01', kind: 'choice', prompt: '$k 题$i',
              options: const ['A', 'B', 'C'], answers: const ['A'], explanation: '选 A'),
    ];
    Widget flow(InMemoryProgressStorage st) => MaterialApp(
          theme: UiTokens.theme(),
          home: ExamFlow(
            subject: SubjectCode.physics,
            scope: ExamScope.unit('u01'),
            title: '第一单元',
            spec: _flowSpec,
            bank: bank,
            userId: UserId('userA'),
            storage: st,
            readiness: const ExamReadiness(ready: true, remainingLessons: 0),
            onStudyLesson: (_) {},
            onExit: () {},
            sync: ExamSync(
              storage: st, subject: SubjectCode.physics, userId: UserId('userA'), bookId: _flowSpec.bookId,
              baseUrl: Uri.parse('https://api.test'), http: srv.call, tokenOf: () => 'tA',
            ),
          ),
        );
    final st1 = InMemoryProgressStorage();
    await t.pumpWidget(flow(st1));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('exam-start')));
    await t.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await t.tap(find.byKey(const Key('exam-option-1')));
      await t.pump();
      if (i < 3) {
        await t.tap(find.byKey(const Key('exam-next')));
        await t.pumpAndSettle();
      }
    }
    await t.tap(find.byKey(const Key('exam-submit')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('exam-confirm-submit')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-score')), findsOneWidget);
    expect(srv.data['userA']!.keys, containsAll(['physics-exam:u01', 'physics-exam:weak']));

    // 另一台设备（空存储）进入考试：先取回，入口页能拿到成绩和还需再练的点。
    final st2 = InMemoryProgressStorage();
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(flow(st2));
    await t.pumpAndSettle();
    final h = ExamHistoryStore(storage: st2, subject: SubjectCode.physics, userId: UserId('userA'), bookId: _flowSpec.bookId);
    expect((await h.load(ExamScope.unit('u01'))).latest, isNotNull);
    expect(await WeakPointStore(storage: st2, subject: SubjectCode.physics, userId: UserId('userA'), bookId: _flowSpec.bookId).all(), isNotEmpty);
  });

  test('开关缺省关闭：不启用、没令牌函数、没地址都返回 null；打开且齐全才创建', () {
    final st = InMemoryProgressStorage();
    ExamSync? make({bool? enabled, String? Function()? tok, Uri? base}) => createExamSync(
          storage: st, subject: SubjectCode.math, userId: UserId('u'), bookId: 'b',
          baseUrl: base, http: FakeServer().call, sessionToken: tok,
          enabled: enabled ?? examSyncEnabled,
        );
    expect(examSyncEnabled, isFalse, reason: '测试构建不带开关时关闭');
    expect(make(tok: () => 't', base: Uri.parse('https://x')), isNull);
    expect(make(enabled: true, base: Uri.parse('https://x')), isNull);
    expect(make(enabled: true, tok: () => 't'), isNull);
    expect(make(enabled: true, tok: () => 't', base: Uri.parse('https://x')), isNotNull);
  });
}
