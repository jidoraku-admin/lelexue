import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/growth_export.dart';
import 'package:lelexue_chemistry/learned_overview.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:shared/core/core.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/progress/progress_store.dart';

const _fake = '''
{"schema":1,"idPrefix":"chemistry.g9.v1.","dropPoint":"u01.k001",
 "knowledgePoints":[{"id":"u01.k001","title":"一"},{"id":"u01.k002","title":"二"},{"id":"u01.k003","title":"三"}],
 "level2Entries":[],"playFiles":{},"lessons":[]}
''';
const _interval = Duration(hours: 24);

void main() {
  final catalog = parseChemistryCatalog(_fake);
  final t0 = DateTime.utc(2026, 12, 1, 8);
  final later = t0.add(const Duration(days: 3));
  String id(String s) => catalog.fullId(s);

  ChemistryScoring fresh() =>
      ChemistryScoring(userId: UserId('u1'), reviewInterval: _interval);
  void star(ChemistryScoring s, String kp, int level) {
    for (var i = 0; i < 5; i++) {
      s.recordAnswer(
        knowledgePointId: id(kp),
        level: level,
        correct: true,
        answeredAt: t0,
        questionId: 'q$i',
      );
    }
  }

  SubjectLearned build(ChemistryScoring s, DateTime now) =>
      buildChemistryLearned(
        scoring: s,
        names: chemistryKnowledgePointNames(catalog: catalog),
        now: now,
        interval: _interval,
      );

  test('空进度', () {
    final r = build(fresh(), later);
    expect(r.learnedCount, 0);
    expect(r.isEmpty, isTrue);
  });

  test('部分进度：2★ 学会，到期的与仅 1★ 的进再玩，直达化学入口', () {
    final s = fresh();
    star(s, 'u01.k001', 2);
    star(s, 'u01.k002', 1);
    final r = build(s, later);
    expect(r.learnedCount, 1);
    expect(r.replay.map((e) => e.id), [id('u01.k001'), id('u01.k002')]);
    expect(r.replay.first.title, '一');
    expect(
      r.replay.every((e) => e.lessonRoute == '/subjects/chemistry'),
      isTrue,
    );
    // 未到期时 2★ 不进再玩
    expect(build(s, t0).replay.map((e) => e.id), [id('u01.k002')]);
  });

  test('全部学会：复习通过后不再列出', () {
    final s = fresh();
    for (final k in ['u01.k001', 'u01.k002', 'u01.k003']) {
      star(s, k, 2);
      s.recordReview(
        knowledgePointId: id(k),
        correct: true,
        answeredAt: later,
      );
    }
    final r = build(s, later);
    expect(r.learnedCount, 3);
    expect(r.allLearned, isTrue);
  });

  test('provider 读本机存储；空用户返回空', () async {
    final storage = InMemoryProgressStorage();
    final s = fresh();
    star(s, 'u01.k001', 2);
    await storage.write(
      ProgressKey(
        subject: SubjectCode.chemistry,
        userId: UserId('u1'),
        scope: 'progress',
      ),
      jsonEncode(s.toJson()),
    );
    final p = ChemistryLearnedProvider(
      userId: 'u1',
      storage: storage,
      catalog: catalog,
      interval: _interval,
      today: () => later,
    );
    expect((await p.load()).learnedCount, 1);
    expect((await p.load(studentId: 'nobody')).isEmpty, isTrue);
    final none = ChemistryLearnedProvider(storage: storage, catalog: catalog);
    expect((await none.load()).isEmpty, isTrue);
  });
}
