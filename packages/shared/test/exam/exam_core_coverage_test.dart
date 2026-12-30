import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

/// 决定 0097：核心点全覆盖、题量上限、大单元分上下、多点题、没考到的点。
ExamSpec _big({int cores = 30, int others = 10, int count = 20, int perQ = 1}) => ExamSpec(
      editionId: 'big.v1',
      volume: 'a',
      midtermUnitIds: const ['u01'],
      defaults: ExamDefaults(unitCount: count, coreKpPerQuestion: perQ),
      units: [
        ExamUnit(unitId: 'u01', title: '大单元', points: [
          for (var i = 1; i <= cores; i++)
            ExamKnowledgePoint(kpId: 'c$i', name: '核心$i', lessonId: 'l${(i + 4) ~/ 5}'),
          for (var i = 1; i <= others; i++)
            ExamKnowledgePoint(
                kpId: 'o$i', name: '识记$i', lessonId: 'l1', kpClass: i.isEven ? ExamKpClass.memo : ExamKpClass.know),
        ]),
        ExamUnit(unitId: 'u02', title: '小单元', points: [
          for (var i = 1; i <= 4; i++) ExamKnowledgePoint(kpId: 's$i', name: 's$i', lessonId: 'm1'),
        ]),
      ],
    );

List<ExamQuestion> _bank(ExamSpec s, {int per = 4, bool pairs = false}) {
  final out = <ExamQuestion>[];
  for (final u in s.units) {
    for (var j = 0; j < u.points.length; j++) {
      final p = u.points[j];
      for (var i = 0; i < per; i++) {
        out.add(ExamQuestion(
          id: '${p.kpId}.q$i', kpId: p.kpId, unitId: u.unitId, kind: 'choice',
          prompt: 'q', options: const ['A', 'B'], answers: const ['A'],
          extraKpIds: pairs && i == 0 && j + 1 < u.points.length ? [u.points[j + 1].kpId] : const [],
        ));
      }
    }
  }
  return out;
}

void main() {
  test('核心点放得下时：核心点全覆盖，总题量不超过上限', () {
    final s = _big(cores: 12, others: 10);
    expect(s.unitPartCount('u01'), 1);
    final p = composeExam(spec: s, scope: ExamScope.unit('u01'), bank: _bank(s), seed: 5);
    expect(p.questions.length, 20);
    final tested = {for (final q in p.questions) ...q.kpIds};
    for (var i = 1; i <= 12; i++) {
      expect(tested, contains('c$i'));
    }
    expect(p.untestedKpIds.every((k) => k.startsWith('o')), isTrue);
  });

  test('大单元分上下：核心点 30 个、题量 20 → 分 2 次，两次合起来全覆盖，各自不超上限', () {
    final s = _big();
    expect(s.unitPartCount('u01'), 2);
    final papers = [
      for (var i = 1; i <= 2; i++)
        composeExam(spec: s, scope: ExamScope.unit('u01', part: i, partCount: 2), bank: _bank(s), seed: 9),
    ];
    for (final p in papers) {
      expect(p.questions.length, lessThanOrEqualTo(20));
    }
    final all = {for (final p in papers) for (final q in p.questions) ...q.kpIds};
    for (var i = 1; i <= 30; i++) {
      expect(all, contains('c$i'));
    }
    expect(ExamScope.unit('u01', part: 2, partCount: 2).id, 'unit-u01-p2');
  });

  test('多点题：一题考两个点，两个点各记一次，省下的名额让给别的点', () {
    final s = _big(cores: 30, others: 0, perQ: 2);
    expect(s.unitPartCount('u01'), 1);
    final p = composeExam(spec: s, scope: ExamScope.unit('u01'), bank: _bank(s, pairs: true), seed: 3);
    expect(p.questions.length, lessThanOrEqualTo(20));
    final r = scoreExam(p, {for (final q in p.questions) q.id: ['A']}, s.defaults);
    expect(r.perKp.map((k) => k.kpId).toSet(), {for (final q in p.questions) ...q.kpIds});
    expect(r.perKp.length, greaterThan(p.questions.length));
  });

  test('识记、了解点抽考：没考过的优先，错过的更优先；没考到的写进 untestedKpIds', () {
    final s = _big(cores: 8, others: 10);
    final seen = {for (var i = 1; i <= 5; i++) 'o$i'};
    final p = composeExam(
      spec: s, scope: ExamScope.unit('u01'), bank: _bank(s), seed: 2,
      history: ExamComposeHistory(seenKpIds: seen, wrongKpIds: {'o1'}),
    );
    final tested = {for (final q in p.questions) ...q.kpIds};
    expect(tested, contains('o1'));
    final newlyTested = tested.where((k) => k.startsWith('o') && !seen.contains(k)).length;
    expect(newlyTested, greaterThanOrEqualTo(1));
    expect(p.untestedKpIds.toSet().intersection(tested), isEmpty);
    expect({...tested, ...p.untestedKpIds}.where((k) => !k.startsWith('s')).length, 18);
  });

  test('校验：核心点缺题报错、识记点缺题只提示；大单元提示分次', () {
    final s = _big();
    final bank = _bank(s)..removeWhere((q) => q.kpId == 'c1' || q.kpId == 'o1');
    final r = validateBank(s, bank);
    expect(r.errors.any((e) => e.contains('c1')), isTrue);
    expect(r.errors.any((e) => e.contains('o1')), isFalse);
    expect(r.gaps.any((e) => e.contains('o1')), isTrue);
    expect(r.gaps.any((e) => e.contains('分 2 次')), isTrue);
  });

  test('规格 JSON：kpClass 读入，缺省按核心点，非法值报错；知识点数不再受题量限制', () {
    String json(String cls) => '''{"editionId":"e","volume":"v","midtermUnitIds":["u1"],"units":[
      {"unitId":"u1","title":"t","points":[${[
      for (var i = 0; i < 25; i++) '{"kpId":"k$i","name":"n","lessonId":"l"${i == 0 ? ',"kpClass":"$cls"' : ''}}'
    ].join(',')}]},{"unitId":"u2","title":"t","points":[{"kpId":"z","name":"n","lessonId":"l"}]}]}''';
    final ok = parseExamSpec(json('B'));
    expect(ok.units.first.points.first.kpClass, ExamKpClass.memo);
    expect(ok.units.first.points[1].kpClass, ExamKpClass.core);
    expect(() => parseExamSpec(json('X')), throwsA(anything));
  });

  testWidgets('结果页写明这次没考到的点，不显示成已掌握', (tester) async {
    final s = _big(cores: 4, others: 30);
    final paper = composeExam(spec: s, scope: ExamScope.unit('u01'), bank: _bank(s), seed: 1);
    final r = scoreExam(paper, {for (final q in paper.questions) q.id: ['A']}, s.defaults);
    expect(paper.untestedKpIds, isNotEmpty);
    await tester.binding.setSurfaceSize(const Size(400, 6000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: ExamResultPage(
      title: 't', spec: s, paper: paper, result: r,
      onStudyLesson: (_) {}, onRetake: () {}, onRetakeWeak: (_) {}, onExit: () {},
    )));
    expect(find.byKey(const Key('exam-untested-title')), findsOneWidget);
    expect(find.byKey(Key('exam-untested-${paper.untestedKpIds.first}')), findsOneWidget);
    expect(find.byKey(Key('exam-kp-${paper.untestedKpIds.first}')), findsNothing);
  });

  test('分次考的单元成绩按题量加权合成', () async {
    final store = ExamHistoryStore(storage: InMemoryProgressStorage(), subject: SubjectCode.math, userId: UserId('zz'));
    for (final e in [(1, 80, 20), (2, 60, 10)]) {
      await store.saveAttempt(
        ExamScope.unit('u01', part: e.$1, partCount: 2),
        ExamAttempt(seed: 1, takenAt: 't', score: e.$2, questionIds: [for (var i = 0; i < e.$3; i++) 'q$i'], kp: const {}),
      );
    }
    expect(await store.combinedUnitScore('u01', 2), 73);
    expect(await store.combinedUnitScore('u02', 2), isNull);
  });
}
