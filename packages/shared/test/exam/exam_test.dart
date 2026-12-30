import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam/exam.dart';
import 'package:shared/progress/progress_store.dart';

Map<String, dynamic> specJson() => {
      'editionId': 'test-ed',
      'volume': 'a',
      'midtermUnitIds': ['u1', 'u2'],
      'units': [
        for (final u in ['u1', 'u2', 'u3'])
          {
            'unitId': u,
            'kps': [
              for (var i = 1; i <= (u == 'u1' ? 4 : 3); i++)
                {'kpId': '$u-k$i', 'name': 'kp $u $i', 'lessonId': '$u-l$i'},
            ],
          },
      ],
    };

ExamBank makeBank(ExamSpec spec, {int perKp = 10, Set<String> practiced = const {}}) {
  final qs = <ExamQuestion>[];
  for (final u in spec.units) {
    for (final k in u.kps) {
      for (var i = 0; i < perKp; i++) {
        qs.add(ExamQuestion(
          id: '${k.kpId}-q$i',
          kpId: k.kpId,
          type: ExamQuestionType.choice,
          prompt: 'q',
          options: const ['A', 'B'],
          acceptedAnswers: const ['A'],
        ));
      }
    }
  }
  return ExamBank(questions: qs, practicedIds: practiced);
}

void main() {
  final spec = parseExamSpec(specJson());
  const composer = ExamComposer();

  group('spec 校验', () {
    test('合法 spec 解析成功，默认值生效', () {
      expect(spec.units.length, 3);
      expect(spec.configFor(const ExamScope.unit('u1')).questionCount, 20);
      expect(spec.configFor(const ExamScope.midterm()).questionCount, 30);
      expect(spec.configFor(const ExamScope.finalExam()).suggestedMinutes, 60);
    });
    test('未知字段、缺字段、kp 不在清单都拒绝并指出路径', () {
      final j = specJson()..['extra'] = 1;
      expect(validateExamSpec(j), contains('extra: 未知字段'));
      final j2 = specJson();
      ((j2['units'] as List)[0] as Map)['kps'][2].remove('lessonId');
      expect(validateExamSpec(j2), contains('units[0].kps[2].lessonId: 缺字段'));
      final errs = validateExamSpec(specJson(), knownKpIds: {'u1-k1'});
      expect(errs.any((e) => e.startsWith('units[0].kps[1].kpId')), isTrue);
    });
    test('配额大于题量拒绝', () {
      final j = specJson()..['overrides'] = {'u1': {'questionCount': 3}};
      expect(validateExamSpec(j).any((e) => e.contains('超过单元测试题量')), isTrue);
      final j2 = specJson()..['defaults'] = {'midterm': {'questionCount': 1}};
      expect(validateExamSpec(j2).any((e) => e.contains('超过期中题量')), isTrue);
    });
    test('midtermUnitIds 含未知单元拒绝', () {
      final j = specJson()..['midtermUnitIds'] = ['nope'];
      expect(validateExamSpec(j).any((e) => e.startsWith('midtermUnitIds[0]')), isTrue);
    });
  });

  group('组卷', () {
    final bank = makeBank(spec);

    test('同种子复现、不同种子换题', () {
      final a = composer.compose(spec, const ExamScope.unit('u1'), bank, const [], 7);
      final b = composer.compose(spec, const ExamScope.unit('u1'), bank, const [], 7);
      final c = composer.compose(spec, const ExamScope.unit('u1'), bank, const [], 8);
      expect(a.questionIds, b.questionIds);
      expect(a.questionIds, isNot(c.questionIds));
    });

    test('单元测试：题量 20，每个知识点至少 1 题，题都在范围内', () {
      final p = composer.compose(spec, const ExamScope.unit('u1'), bank, const [], 1);
      expect(p.questions.length, 20);
      final kps = p.questions.map((q) => q.kpId).toSet();
      expect(kps, {'u1-k1', 'u1-k2', 'u1-k3', 'u1-k4'});
      expect(p.questionIds.toSet().length, 20);
    });

    test('期中期末：每个单元至少 1 题，范围正确', () {
      final m = composer.compose(spec, const ExamScope.midterm(), bank, const [], 3);
      expect(m.questions.length, 30);
      final mu = m.questions.map((q) => spec.unitOfKp(q.kpId)).toSet();
      expect(mu, {'u1', 'u2'});
      final f = composer.compose(spec, const ExamScope.finalExam(), bank, const [], 3);
      expect(f.questions.length, 40);
      expect(f.questions.map((q) => spec.unitOfKp(q.kpId)).toSet(), {'u1', 'u2', 'u3'});
    });

    test('期末后半册权重更高', () {
      final f = composer.compose(spec, const ExamScope.finalExam(), bank, const [], 5);
      final later = f.questions.where((q) => spec.unitOfKp(q.kpId) == 'u3').length;
      expect(later, greaterThanOrEqualTo(22)); // 40 题的 60% = 24，容差 2
      expect(later, lessThanOrEqualTo(26));
    });

    test('错过的知识点权重 ×1.5', () {
      final hist = [
        ExamRecord(seed: 1, at: DateTime(2026), score: 50, kpRates: {'u1-k1': 0.0}, questionIds: const []),
      ];
      var withMiss = 0;
      var without = 0;
      for (var s = 0; s < 20; s++) {
        withMiss += composer
            .compose(spec, const ExamScope.unit('u1'), bank, hist, s)
            .questions
            .where((q) => q.kpId == 'u1-k1')
            .length;
        without += composer
            .compose(spec, const ExamScope.unit('u1'), bank, const [], s)
            .questions
            .where((q) => q.kpId == 'u1-k1')
            .length;
      }
      expect(withMiss, greaterThan(without));
    });

    test('考试优先池占比 ≥ 50%', () {
      for (final scope in [const ExamScope.unit('u2'), const ExamScope.midterm(), const ExamScope.finalExam()]) {
        for (var s = 0; s < 10; s++) {
          final p = composer.compose(spec, scope, bank, const [], s);
          expect(p.priorityCount / p.questions.length, greaterThanOrEqualTo(0.5), reason: '${scope.examId}#$s');
          expect(p.priorityCount, p.questions.where((q) => bank.isPriority(q.id)).length);
        }
      }
    });

    test('显式优先池覆盖哈希划分', () {
      final b = ExamBank(questions: bank.questions, priorityIds: {'u1-k1-q0'});
      expect(b.isPriority('u1-k1-q0'), isTrue);
      expect(b.isPriority('u1-k1-q1'), isFalse);
    });

    test('优先选平时没练过的题', () {
      final practiced = {for (final q in bank.questions.where((q) => q.id.endsWith('q0') || q.id.endsWith('q1'))) q.id};
      final b = makeBank(spec, practiced: practiced);
      final p = composer.compose(spec, const ExamScope.unit('u3'), b, const [], 2);
      final hit = p.questionIds.where(practiced.contains).length;
      expect(hit, lessThanOrEqualTo(p.questions.length ~/ 3));
    });

    test('重考不重复最近 3 次出的题', () {
      final big = makeBank(spec, perKp: 30);
      final hist = <ExamRecord>[];
      final all = <String>{};
      for (var run = 0; run < 3; run++) {
        final p = composer.compose(spec, const ExamScope.unit('u1'), big, hist, 100 + run);
        all.addAll(p.questionIds);
        hist.insert(0, ExamRecord(seed: 100 + run, at: DateTime(2026), score: 70, kpRates: const {}, questionIds: p.questionIds));
      }
      final next = composer.compose(spec, const ExamScope.unit('u1'), big, hist, 999);
      expect(next.questionIds.where(all.contains), isEmpty);
    });

    test('题池不足时先用没出过的，再允许重复', () {
      final small = makeBank(spec, perKp: 6); // u1 共 24 题
      final first = composer.compose(spec, const ExamScope.unit('u1'), small, const [], 1);
      final hist = [ExamRecord(seed: 1, at: DateTime(2026), score: 1, kpRates: const {}, questionIds: first.questionIds)];
      final second = composer.compose(spec, const ExamScope.unit('u1'), small, hist, 2);
      expect(second.questions.length, 20);
      final repeated = second.questionIds.where(first.questionIds.contains).length;
      expect(repeated, 16); // 24 题里 4 题没出过，其余 16 题只能重复
    });

    test('只考没掌握的知识点', () {
      final p = composer.compose(spec, const ExamScope.unit('u1', onlyKpIds: {'u1-k2'}), bank, const [], 1);
      expect(p.questions.map((q) => q.kpId).toSet(), {'u1-k2'});
      expect(p.questions.length, 10); // 题库只有 10 题
    });

    test('题库缺口：没题的知识点跳过，不崩', () {
      final b = ExamBank(questions: [for (final q in bank.questions) if (q.kpId != 'u1-k1') q]);
      final p = composer.compose(spec, const ExamScope.unit('u1'), b, const [], 1);
      expect(p.questions.any((q) => q.kpId == 'u1-k1'), isFalse);
      expect(p.questions.length, 20);
    });

    test('稳定哈希固定值（跨平台一致）', () {
      expect(ExamBank.stableHash(''), 0x811C9DC5);
      expect(ExamBank.stableHash('a'), 0xE40C292C);
    });
  });

  group('评分', () {
    test('分值总和恒为 100，最大余数法', () {
      for (var n = 1; n <= 60; n++) {
        final pts = ExamScorer.allocatePoints(n);
        expect(pts.length, n);
        expect(pts.fold<int>(0, (a, b) => a + b), 100, reason: 'n=$n');
        expect(pts.reduce((a, b) => a > b ? a : b) - pts.reduce((a, b) => a < b ? a : b), lessThanOrEqualTo(1));
      }
      expect(ExamScorer.allocatePoints(30).where((p) => p == 4).length, 10);
    });

    test('评级边界 59/60/79/80', () {
      expect(ExamGrade.of(59), ExamGrade.reinforce);
      expect(ExamGrade.of(60), ExamGrade.pass);
      expect(ExamGrade.of(79), ExamGrade.pass);
      expect(ExamGrade.of(80), ExamGrade.mastered);
    });

    final paper = composer.compose(spec, const ExamScope.unit('u1'), makeBank(spec), const [], 4);
    const scorer = ExamScorer();

    test('满分、零分', () {
      final full = scorer.score(paper, {for (final q in paper.questions) q.id: 'A'});
      expect(full.score, 100);
      expect(full.grade, ExamGrade.mastered);
      expect(full.unmasteredKpIds, isEmpty);
      final zero = scorer.score(paper, const {});
      expect(zero.score, 0);
      expect(zero.grade, ExamGrade.reinforce);
      expect(zero.masteredKpIds, isEmpty);
    });

    test('答案规范化：空白与大小写', () {
      expect(paper.questions.first.isCorrect(' a '), isTrue);
      expect(paper.questions.first.isCorrect('B'), isFalse);
      expect(paper.questions.first.isCorrect(null), isFalse);
      expect(paper.questions.first.isCorrect('  '), isFalse);
    });

    test('部分分与分知识点没掌握判定', () {
      final wrongKp = paper.questions.first.kpId;
      final answers = {
        for (final q in paper.questions) q.id: q.kpId == wrongKp ? 'B' : 'A',
      };
      final r = scorer.score(paper, answers);
      final lost = [
        for (var i = 0; i < paper.questions.length; i++)
          if (paper.questions[i].kpId == wrongKp) paper.points[i],
      ].fold<int>(0, (a, b) => a + b);
      expect(r.score, 100 - lost);
      expect(r.unmasteredKpIds, [wrongKp]);
      expect(r.kpRates[wrongKp], 0);
      expect(r.perKp.length, 4);
    });

    test('得分率 80% 算掌握、低于算没掌握', () {
      expect(const ExamKpScore(kpId: 'k', earned: 8, total: 10).mastered, isTrue);
      expect(const ExamKpScore(kpId: 'k', earned: 7, total: 10).mastered, isFalse);
    });
  });

  group('存储', () {
    ExamHistoryStore make(InMemoryProgressStorage s) => ExamHistoryStore.local(
          storage: s,
          subject: SubjectCode.math,
          userId: UserId('u-1'),
          examId: 'u1',
        );
    ExamRecord rec(int i) => ExamRecord(
          seed: i,
          at: DateTime.fromMillisecondsSinceEpoch(1700000000000 + i),
          score: i,
          kpRates: {'k$i': 0.5},
          questionIds: ['q$i'],
        );

    test('保存—读取往返；键为 exam.<id>', () async {
      final s = InMemoryProgressStorage();
      final store = make(s);
      await store.submit(rec(1));
      final back = await make(s).last();
      expect(back!.seed, 1);
      expect(back.kpRates, {'k1': 0.5});
      expect(back.questionIds, ['q1']);
      final key = ProgressKey(subject: SubjectCode.math, userId: UserId('u-1'), scope: 'exam.u1');
      expect(await s.read(key), isNotNull);
    });

    test('只留最近 10 次，新到旧', () async {
      final store = make(InMemoryProgressStorage());
      for (var i = 1; i <= 13; i++) {
        await store.submit(rec(i));
      }
      final r = await store.records();
      expect(r.length, 10);
      expect(r.first.seed, 13);
      expect(r.last.seed, 4);
    });

    test('中途退出恢复草稿；交卷清草稿且不丢历史', () async {
      final s = InMemoryProgressStorage();
      final store = make(s);
      await store.submit(rec(1));
      await store.saveDraft(ExamDraft(
        seed: 9,
        questionIds: const ['a', 'b'],
        answers: const {'a': 'A'},
        currentIndex: 1,
        startedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      ));
      final d = await make(s).draft();
      expect(d!.seed, 9);
      expect(d.answers, {'a': 'A'});
      expect(d.currentIndex, 1);
      expect((await make(s).records()).length, 1);
      await store.submit(rec(2));
      expect(await store.draft(), isNull);
      expect((await store.records()).length, 2);
    });

    test('数据损坏当作没有历史', () async {
      final s = InMemoryProgressStorage();
      await s.write(ProgressKey(subject: SubjectCode.math, userId: UserId('u-1'), scope: 'exam.u1'), '{bad');
      expect(await make(s).records(), isEmpty);
    });

    test('服务端实现位为空操作', () async {
      const sink = RemoteExamResultSink();
      await sink.addRecord(rec(1));
      expect(await sink.records(), isEmpty);
    });
  });

  group('开放', () {
    test('单元内各课完成才 ready，否则列出未完成课', () {
      final done = {'u1-l1', 'u1-l2'};
      final gate = LessonDoneExamGate(spec: spec, isLessonDone: done.contains);
      final r = gate.evaluate(const ExamScope.unit('u1'));
      expect(r.ready, isFalse);
      expect(r.pendingLessonIds, ['u1-l3', 'u1-l4']);
      expect(r.canEnter, isTrue); // 「先试试」
      done.addAll(['u1-l3', 'u1-l4']);
      expect(gate.isReady(const ExamScope.unit('u1')), isTrue);
    });
    test('期中只看分界前单元；期末看全册', () {
      final done = {for (final u in spec.units.take(2)) for (final k in u.kps) k.lessonId};
      final gate = LessonDoneExamGate(spec: spec, isLessonDone: done.contains);
      expect(gate.isReady(const ExamScope.midterm()), isTrue);
      expect(gate.isReady(const ExamScope.finalExam()), isFalse);
    });
    test('UNLOCK_ALL 开启时一律 ready，且仍走真实组卷', () {
      final gate = LessonDoneExamGate(spec: spec, isLessonDone: (_) => false, unlockAll: true);
      expect(gate.isReady(const ExamScope.finalExam()), isTrue);
      final p = composer.compose(spec, const ExamScope.finalExam(), makeBank(spec), const [], 1);
      expect(p.questions.length, 40);
    });
  });
}
