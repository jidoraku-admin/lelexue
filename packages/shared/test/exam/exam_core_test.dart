import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

ExamSpec _spec(
        {int units = 4,
        int kpsPer = 3,
        ExamDefaults d = const ExamDefaults()}) =>
    ExamSpec(
      editionId: 'test.v1',
      volume: 'a',
      midtermUnitIds: [for (var u = 1; u <= units ~/ 2; u++) 'u0$u'],
      defaults: d,
      units: [
        for (var u = 1; u <= units; u++)
          ExamUnit(unitId: 'u0$u', title: '单元$u', points: [
            for (var k = 1; k <= kpsPer; k++)
              ExamKnowledgePoint(
                  kpId: 'u0$u.k$k', name: 'k$k', lessonId: 'u0$u.l$k'),
          ]),
      ],
    );

List<ExamQuestion> _bank(ExamSpec s, {int per = 12}) => [
      for (final u in s.units)
        for (final p in u.points)
          for (var i = 0; i < per; i++)
            ExamQuestion(
              id: '${p.kpId}.q$i',
              kpId: p.kpId,
              unitId: u.unitId,
              kind: 'choice',
              prompt: '题 ${p.kpId} $i',
              options: const ['A', 'B'],
              answers: const ['A'],
            ),
    ];

ExamSpec _bigUnitSpec(
        {required int core, required int other, int unitCount = 20}) =>
    ExamSpec(
      editionId: 'big',
      volume: 'a',
      midtermUnitIds: const ['u01'],
      defaults: ExamDefaults(unitCount: unitCount),
      units: [
        ExamUnit(unitId: 'u01', title: '大单元', points: [
          for (var k = 1; k <= core + other; k++)
            ExamKnowledgePoint(
                kpId: 'u01.k$k',
                name: 'k$k',
                lessonId: 'l$k',
                kpClass: k <= core
                    ? ExamKpClass.a
                    : (k.isEven ? ExamKpClass.b : ExamKpClass.c)),
        ]),
        const ExamUnit(unitId: 'u02', title: '二', points: [
          ExamKnowledgePoint(kpId: 'u02.k1', name: 'x', lessonId: 'l')
        ]),
      ],
    );

void main() {
  final spec = _spec();
  final bank = _bank(spec);
  final bigBank = _bank(spec, per: 40);

  group('组卷', () {
    test('单元测试：每个知识点至少 1 题，题量 20，题都在本单元内', () {
      final p = composeExam(
          spec: spec, scope: ExamScope.unit('u01'), bank: bank, seed: 1);
      expect(p.questions.length, 20);
      for (final k in spec.unit('u01')!.points) {
        expect(p.questions.where((q) => q.kpId == k.kpId), isNotEmpty);
      }
      expect(p.questions.every((q) => q.unitId == 'u01'), isTrue);
      expect(p.questions.map((q) => q.id).toSet().length, 20);
      expect(p.points.fold<int>(0, (a, b) => a + b), 100);
    });

    test('同种子同卷，不同种子换题', () {
      List<String> ids(int s) => composeExam(
              spec: spec, scope: ExamScope.unit('u02'), bank: bank, seed: s)
          .questions
          .map((q) => q.id)
          .toList();
      expect(ids(7), ids(7));
      expect(ids(7), isNot(ids(8)));
    });

    test('期中只含上半册各单元，每单元至少 1 题；期末每单元至少 1 题且后半册题多', () {
      final mid = composeExam(
          spec: spec, scope: const ExamScope.midterm(), bank: bank, seed: 3);
      expect(mid.questions.length, 30);
      expect(mid.questions.map((q) => q.unitId).toSet(), {'u01', 'u02'});
      final fin = composeExam(
          spec: spec, scope: const ExamScope.final_(), bank: bank, seed: 3);
      expect(fin.questions.length, 40);
      expect(fin.questions.map((q) => q.unitId).toSet(),
          {'u01', 'u02', 'u03', 'u04'});
      int n(String u) => fin.questions.where((q) => q.unitId == u).length;
      expect(n('u03') + n('u04'), greaterThan(n('u01') + n('u02')));
      expect(n('u03') + n('u04'), 24);
    });

    test('重考避开最近出过的题', () {
      final a = composeExam(
          spec: spec, scope: ExamScope.unit('u01'), bank: bigBank, seed: 1);
      final b = composeExam(
        spec: spec,
        scope: ExamScope.unit('u01'),
        bank: bigBank,
        seed: 2,
        history: ExamComposeHistory(
            recentQuestionIds: {for (final q in a.questions) q.id}),
      );
      expect(
          b.questions
              .map((q) => q.id)
              .toSet()
              .intersection(a.questions.map((q) => q.id).toSet()),
          isEmpty);
    });

    test('错过的知识点配额更多', () {
      int kp1(int seed, Set<String> wrong) => composeExam(
            spec: spec,
            scope: ExamScope.unit('u01'),
            bank: bank,
            seed: seed,
            history: ExamComposeHistory(wrongKpIds: wrong),
          ).questions.where((q) => q.kpId == 'u01.k1').length;
      expect(kp1(1, {'u01.k1'}), greaterThan(kp1(1, {})));
    });

    test('考试优先池占比不低于 50%（题库够时）', () {
      for (var s = 0; s < 20; s++) {
        final p = composeExam(
            spec: spec, scope: ExamScope.unit('u03'), bank: bigBank, seed: s);
        expect(p.poolShare, greaterThanOrEqualTo(0.5), reason: 'seed $s');
      }
    });

    test('核心点完全没题：记缺口，同单元其他知识点补位，不重复出题', () {
      final small = [..._bank(spec, per: 12).where((q) => q.kpId != 'u01.k1')];
      final p = composeExam(
          spec: spec, scope: ExamScope.unit('u01'), bank: small, seed: 1);
      expect(p.shortfalls['u01.k1'], isNotNull);
      expect(p.questions.length, 20);
      expect(p.questions.map((q) => q.id).toSet().length, 20);
    });

    test('只考没掌握的知识点', () {
      final p = composeExam(
          spec: spec,
          scope: ExamScope.unit('u01'),
          bank: bank,
          seed: 1,
          onlyKpIds: {'u01.k2'});
      expect(p.questions.every((q) => q.kpId == 'u01.k2'), isTrue);
      expect(p.questions.length, 2);
    });

    test('分值总和恒 100（含不能整除的题数）', () {
      for (final n in [1, 3, 7, 20, 30, 33, 40, 97]) {
        final pts = splitPoints(n);
        expect(pts.fold<int>(0, (a, b) => a + b), 100, reason: '$n');
        expect(
            pts.reduce((a, b) => a > b ? a : b) -
                pts.reduce((a, b) => a < b ? a : b),
            lessThanOrEqualTo(1));
      }
    });
  });

  group('评分', () {
    final paper = composeExam(
        spec: spec, scope: ExamScope.unit('u01'), bank: bank, seed: 1);
    Map<String, List<String>> allRight() => {
          for (final q in paper.questions) q.id: ['A']
        };

    test('满分、零分、部分分', () {
      expect(scoreExam(paper, allRight(), spec.defaults).score, 100);
      expect(scoreExam(paper, {}, spec.defaults).score, 0);
      final half = {
        for (final q in paper.questions.take(10)) q.id: ['A']
      };
      final r = scoreExam(paper, half, spec.defaults);
      expect(r.score, paper.points.take(10).fold<int>(0, (a, b) => a + b));
    });

    test('评级边界 59/60/79/80', () {
      const d = ExamDefaults();
      expect(levelOf(59, d), ExamLevel.again);
      expect(levelOf(60, d), ExamLevel.pass);
      expect(levelOf(79, d), ExamLevel.pass);
      expect(levelOf(80, d), ExamLevel.mastered);
    });

    test('答案比较：忽略大小写与空白，多答案按集合', () {
      const q = ExamQuestion(
          id: 'x',
          kpId: 'k',
          unitId: 'u',
          kind: 'fill',
          prompt: '',
          answers: ['Cat', 'dog']);
      expect(isAnswerCorrect(q, [' dog', 'cat ']), isTrue);
      expect(isAnswerCorrect(q, ['cat']), isFalse);
      expect(isAnswerCorrect(q, []), isFalse);
      expect(isAnswerCorrect(q, ['cat', 'dog', 'fish']), isFalse);
    });

    test('分知识点：全错的知识点列为没掌握，得分率 80% 算掌握', () {
      final wrongKp = paper.questions
          .where((q) => q.kpId == 'u01.k1')
          .map((q) => q.id)
          .toSet();
      final ans = {
        for (final q in paper.questions)
          if (!wrongKp.contains(q.id)) q.id: ['A']
      };
      final r = scoreExam(paper, ans, spec.defaults);
      expect(r.unmasteredKpIds, ['u01.k1']);
      expect(r.perKp.where((k) => k.kpId != 'u01.k1').every((k) => k.mastered),
          isTrue);
      // 5 题对 4 题 = 80% 掌握；对 3 题 = 60% 没掌握。
      const d = ExamDefaults();
      expect(4 * 100 >= d.masterScore * 5, isTrue);
      expect(3 * 100 >= d.masterScore * 5, isFalse);
    });

    test('未作答与答错同样算错，answered 只数作答的', () {
      final r = scoreExam(
          paper,
          {
            paper.questions.first.id: ['B']
          },
          spec.defaults);
      expect(r.score, 0);
      expect(r.answered, 1);
    });
  });

  group('数据解析与校验', () {
    const good = '''
{"editionId":"e","volume":"a","midtermUnitIds":["u01"],
 "units":[{"unitId":"u01","title":"一","points":[{"kpId":"k1","name":"n","lessonId":"l1"}]},
          {"unitId":"u02","title":"二","points":[{"kpId":"k2","name":"n","lessonId":"l2","weight":2}]}]}''';

    test('合法数据解析成功，默认值生效', () {
      final s = parseExamSpec(good);
      expect(s.units.length, 2);
      expect(s.units[1].points.first.weight, 2);
      expect(s.defaults.unitCount, 20);
    });

    test('未知字段、缺字段、midterm 单元不存在、重复 kp 均被拒绝并指出路径', () {
      void bad(String json, String part) {
        expect(
          () => parseExamSpec(json),
          throwsA(isA<ExamSpecFormatException>()
              .having((e) => e.toString(), 'msg', contains(part))),
        );
      }

      bad(good.replaceFirst('"volume":"a",', '"volume":"a","x":1,'), r'$.x');
      bad(good.replaceFirst('"lessonId":"l1"', '"zz":1'), 'lessonId');
      bad(good.replaceFirst('["u01"]', '["u09"]'), 'u09');
      bad(good.replaceFirst('"k2"', '"k1"'), '重复');
      bad(good.replaceFirst('["u01"]', '["u01","u02"]'), '上半册');
      bad('[]', '根');
    });

    test('题库校验：超纲、单元对不上、没有题的知识点是错误；题少是缺口', () {
      final s = parseExamSpec(good);
      const q = ExamQuestion(
          id: 'a',
          kpId: 'k1',
          unitId: 'u01',
          kind: 'c',
          prompt: '',
          answers: ['A']);
      const out = ExamQuestion(
          id: 'b',
          kpId: 'zz',
          unitId: 'u01',
          kind: 'c',
          prompt: '',
          answers: ['A']);
      final r = validateBank(s, [q, out]);
      expect(r.errors.any((e) => e.contains('超纲')), isTrue);
      expect(
          r.errors.any((e) => e.contains('k2') && e.contains('没有任何题')), isTrue);
      // 核心点（缺省 A）不足 2 题是错误，不能重考换题。
      expect(r.errors.any((e) => e.contains('k1') && e.contains('至少要 2 题')),
          isTrue);
    });

    test('kpClass 解析：缺省按 A，B/C 合法，其他值被拒绝', () {
      const base =
          r'''{"editionId":"e","volume":"v","midtermUnitIds":["u01"],"units":[
        {"unitId":"u01","title":"t","points":[{"kpId":"a","name":"a","lessonId":"l"},{"kpId":"b","name":"b","lessonId":"l","kpClass":"B"}]},
        {"unitId":"u02","title":"t","points":[{"kpId":"c","name":"c","lessonId":"l","kpClass":"C"}]}]}''';
      final s = parseExamSpec(base);
      expect(s.units[0].points[0].kpClass, ExamKpClass.a);
      expect(s.units[0].points[1].kpClass, ExamKpClass.b);
      expect(s.units[1].points[0].kpClass, ExamKpClass.c);
      expect(
          () => parseExamSpec(
              base.replaceFirst('"kpClass":"B"', '"kpClass":"X"')),
          throwsA(isA<ExamSpecFormatException>()));
    });

    test('校验：识记点不足 2 题只是缺口；超 40 个知识点的单元不再被 spec 拒绝', () {
      final s = _bigUnitSpec(core: 3, other: 1);
      final r = validateBank(s, [
        for (final p in s.units[0].points)
          for (var i = 0; i < (p.kpClass == ExamKpClass.a ? 2 : 1); i++)
            ExamQuestion(
                id: '${p.kpId}.$i',
                kpId: p.kpId,
                unitId: 'u01',
                kind: 'c',
                prompt: '',
                answers: const ['A']),
        for (var i = 0; i < 2; i++)
          ExamQuestion(
              id: 'x$i',
              kpId: 'u02.k1',
              unitId: 'u02',
              kind: 'c',
              prompt: '',
              answers: const ['A']),
      ]);
      expect(r.errors, isEmpty);
      expect(r.gaps.length, 1);
      final big = _bigUnitSpec(core: 30, other: 12);
      expect(big.units[0].points.length, 42);
    });
  });

  group('0097 题量上限与核心点覆盖', () {
    test('42 个知识点的单元：题量不超上限，核心点全覆盖，一题可盖多个点', () {
      final s = _bigUnitSpec(core: 18, other: 24);
      final bank = [
        for (final p in s.units[0].points)
          for (var i = 0; i < 3; i++)
            ExamQuestion(
              id: '${p.kpId}.$i', kpId: p.kpId, unitId: 'u01', kind: 'choice',
              prompt: 'x',
              options: const ['A', 'B'], answers: const ['A'],
              // 每个核心点的第 0 题顺带考后一个点。
              extraKpIds:
                  i == 0 && p.kpClass == ExamKpClass.a && p.kpId != 'u01.k18'
                      ? ['u01.k${int.parse(p.kpId.substring(5)) + 1}']
                      : const [],
            ),
      ];
      final p = composeExam(
          spec: s, scope: ExamScope.unit('u01'), bank: bank, seed: 5);
      expect(p.questions.length, lessThanOrEqualTo(20));
      expect(p.partCount, 1);
      final covered = {for (final q in p.questions) ...q.kpIds};
      for (final k
          in s.units[0].points.where((k) => k.kpClass == ExamKpClass.a)) {
        expect(covered, contains(k.kpId));
      }
      expect(p.questions.map((q) => q.id).toSet().length, p.questions.length);
      expect(p.shortfalls, isEmpty);
      // 评分：一题记多个点各一次结果。
      final multi = p.questions.firstWhere((q) => q.extraKpIds.isNotEmpty);
      final r = scoreExam(
          p,
          {
            multi.id: const ['A']
          },
          s.defaults);
      final got = {for (final k in r.perKp) k.kpId: k};
      expect(got[multi.kpId]!.correct, greaterThanOrEqualTo(1));
      expect(got[multi.extraKpIds.first]!.correct, greaterThanOrEqualTo(1));
    });

    test('识记、了解点抽考：优先没考过和错过的，换种子轮换', () {
      final s = _bigUnitSpec(core: 4, other: 30);
      final bank = [
        for (final p in s.units[0].points)
          for (var i = 0; i < 3; i++)
            ExamQuestion(
                id: '${p.kpId}.$i',
                kpId: p.kpId,
                unitId: 'u01',
                kind: 'c',
                prompt: 'x',
                options: const ['A', 'B'],
                answers: const ['A']),
      ];
      final others = [
        for (final p in s.units[0].points)
          if (p.kpClass != ExamKpClass.a) p.kpId
      ];
      final seen = {...others.take(20)};
      final p = composeExam(
          spec: s,
          scope: ExamScope.unit('u01'),
          bank: bank,
          seed: 1,
          history: ExamComposeHistory(seenKpIds: seen));
      final tested = {for (final q in p.questions) q.kpId};
      final unseen = others.skip(20).toSet();
      expect(tested.containsAll(unseen), isTrue, reason: '没考过的（10 个）都先抽到');
      final wrong = others.first;
      final p2 = composeExam(
        spec: s,
        scope: ExamScope.unit('u01'),
        bank: bank,
        seed: 2,
        history:
            ExamComposeHistory(seenKpIds: {...others}, wrongKpIds: {wrong}),
      );
      expect(p2.questions.any((q) => q.kpId == wrong), isTrue,
          reason: '错过的优先抽');
      final a = composeExam(
          spec: s,
          scope: ExamScope.unit('u01'),
          bank: bank,
          seed: 1,
          history: ExamComposeHistory(seenKpIds: {...others}));
      final b = composeExam(
          spec: s,
          scope: ExamScope.unit('u01'),
          bank: bank,
          seed: 2,
          history: ExamComposeHistory(seenKpIds: {...others}));
      expect({for (final q in a.questions) q.kpId},
          isNot({for (final q in b.questions) q.kpId}));
    });

    test('核心点放不下：分上下两次，各自覆盖本部分核心点，合起来全覆盖，成绩合成', () {
      final s = _bigUnitSpec(core: 41, other: 0, unitCount: 25);
      final bank = [
        for (final p in s.units[0].points)
          for (var i = 0; i < 2; i++)
            ExamQuestion(
                id: '${p.kpId}.$i',
                kpId: p.kpId,
                unitId: 'u01',
                kind: 'c',
                prompt: 'x',
                options: const ['A', 'B'],
                answers: const ['A']),
      ];
      final p0 = composeExam(
          spec: s, scope: ExamScope.unit('u01'), bank: bank, seed: 3, part: 0);
      final p1 = composeExam(
          spec: s, scope: ExamScope.unit('u01'), bank: bank, seed: 3, part: 1);
      expect(p0.partCount, 2);
      expect(p1.part, 1);
      expect(p0.questions.length, lessThanOrEqualTo(25));
      expect(p1.questions.length, lessThanOrEqualTo(25));
      final all = {
        for (final q in [...p0.questions, ...p1.questions]) q.kpId
      };
      expect(all.length, 41);
      expect(p0.points.fold<int>(0, (a, b) => a + b), 100);
      // part 超界取最后一部分。
      expect(
          composeExam(
                  spec: s,
                  scope: ExamScope.unit('u01'),
                  bank: bank,
                  seed: 3,
                  part: 9)
              .part,
          1);
      expect(combinePartScores([80, 61]), 71);
      expect(combinePartScores([80, null]), isNull);
    });

    test('分部分成绩：存储往返，两部分都考了才有合成成绩；seenKpIds 汇总', () async {
      final h = ExamHistory(attempts: [
        const ExamAttempt(
            seed: 1,
            takenAt: 't1',
            score: 90,
            questionIds: ['a'],
            kp: {
              'k1': [1, 1, 1]
            },
            part: 0,
            partCount: 2),
      ]);
      expect(h.combinedScore, isNull);
      final h2 = ExamHistory(attempts: [
        ...h.attempts,
        const ExamAttempt(
            seed: 1,
            takenAt: 't2',
            score: 70,
            questionIds: ['b'],
            kp: {
              'k2': [0, 1, 0]
            },
            part: 1,
            partCount: 2),
      ]);
      expect(h2.combinedScore, 80);
      expect(h2.seenKpIds, {'k1', 'k2'});
      final back = ExamAttempt.fromJson(h2.attempts.last.toJson());
      expect(back.part, 1);
      expect(back.partCount, 2);
      expect(
          ExamDraft.fromJson(
                  const ExamDraft(seed: 1, answers: {}, part: 1).toJson())
              .part,
          1);
    });
  });

  group('开放条件', () {
    test('各课 2★ 才算就绪；没到不锁死；全解锁开关恒开放', () {
      final stars = <String, int>{'u01.l1': 2, 'u01.l2': 1, 'u01.l3': 3};
      final gate = LessonStarsGate(spec: spec, starsOf: (l) => stars[l] ?? 0);
      final r = gate.readiness(ExamScope.unit('u01'));
      expect(r.ready, isFalse);
      expect(r.remainingLessons, 1);
      expect(r.canEnter, isTrue);
      stars['u01.l2'] = 2;
      expect(gate.readiness(ExamScope.unit('u01')).ready, isTrue);
      expect(gate.readiness(ExamScope.unit('u02')).ready, isFalse);
      final open =
          LessonStarsGate(spec: spec, starsOf: (_) => 0, unlockAll: true);
      expect(open.readiness(const ExamScope.final_()).ready, isTrue);
    });
  });

  group('成绩存储', () {
    final user = UserId('u-1');
    ExamHistoryStore store(ProgressStorage s, {ExamResultSink? sink}) =>
        ExamHistoryStore(
          storage: s,
          subject: SubjectCode.math,
          userId: user,
          sink: sink ?? const NoopExamResultSink(),
          keepAttempts: 3,
        );
    ExamAttempt att(int n, {Map<String, List<int>>? kp}) => ExamAttempt(
        seed: n,
        takenAt: '2026-12-30T0$n:00:00Z',
        score: n * 10,
        questionIds: ['q$n'],
        kp: kp ??
            {
              'k1': [1, 2, 0]
            });

    test('保存—读取往返；只留最近 N 次；交卷清草稿', () async {
      final s = InMemoryProgressStorage();
      final st = store(s);
      final sc = ExamScope.unit('u01');
      await st.saveDraft(
          sc,
          const ExamDraft(
              seed: 5,
              answers: {
                'q1': ['A']
              },
              index: 2,
              onlyKpIds: ['k1']));
      final h = await st.load(sc);
      expect(h.draft!.answers['q1'], ['A']);
      expect(h.draft!.onlyKpIds, ['k1']);
      for (var n = 1; n <= 4; n++) {
        await st.saveAttempt(sc, att(n));
      }
      final h2 = await st.load(sc);
      expect(h2.attempts.map((a) => a.seed), [2, 3, 4]);
      expect(h2.draft, isNull);
      expect(h2.recentQuestionIds(2), {'q4', 'q3'});
      expect(h2.latest!.unmasteredKpIds, {'k1'});
    });

    test('存储键符合进度键规范且不含用户编号明文', () async {
      final s = InMemoryProgressStorage();
      await store(s).saveAttempt(ExamScope.unit('u01'), att(1));
      final key = ProgressKey(
          subject: SubjectCode.math, userId: user, scope: 'exam.unit-u01');
      expect(await s.read(key), isNotNull);
    });

    test('损坏的记录当作没有；服务端 sink 报错不影响本机记录', () async {
      final s = InMemoryProgressStorage();
      final key = ProgressKey(
          subject: SubjectCode.math, userId: user, scope: 'exam.midterm');
      await s.write(key, 'not json');
      final st = store(s, sink: _ThrowingSink());
      expect((await st.load(const ExamScope.midterm())).attempts, isEmpty);
      await st.saveAttempt(const ExamScope.midterm(), att(1));
      expect((await st.load(const ExamScope.midterm())).attempts.length, 1);
    });

    test('wrongKpIds 合并各范围最近一次没掌握的知识点', () async {
      final s = InMemoryProgressStorage();
      final st = store(s);
      await st.saveAttempt(
          ExamScope.unit('u01'),
          att(1, kp: {
            'a': [0, 2, 0],
            'b': [2, 2, 1]
          }));
      await st.saveAttempt(
          ExamScope.unit('u02'),
          att(2, kp: {
            'c': [0, 1, 0]
          }));
      expect(
          await st.wrongKpIds([
            ExamScope.unit('u01'),
            ExamScope.unit('u02'),
            ExamScope.unit('u03')
          ]),
          {'a', 'c'});
    });
  });
}

class _ThrowingSink implements ExamResultSink {
  @override
  Future<void> submit(ExamScope scope, ExamAttempt attempt) async =>
      throw StateError('offline');
}
