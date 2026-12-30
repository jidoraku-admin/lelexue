import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

// 练习与考试共用「还需再练」记录：练习没掌握的点下次单元考一定抽到；考试答错的点在练习、复习里显示还需再练。
ExamSpec _spec() => ExamSpec(
      editionId: 'pep', volume: 'g3a', midtermUnitIds: const ['u01'],
      defaults: const ExamDefaults(unitCount: 8),
      units: [
        ExamUnit(unitId: 'u01', title: '一', points: [
          for (var i = 1; i <= 4; i++) ExamKnowledgePoint(kpId: 'c$i', name: '核心$i', lessonId: 'l$i'),
          for (var i = 1; i <= 12; i++)
            ExamKnowledgePoint(kpId: 'b$i', name: '识记$i', lessonId: 'l1', kpClass: ExamKpClass.b),
        ]),
        const ExamUnit(unitId: 'u02', title: '二', points: [ExamKnowledgePoint(kpId: 'z', name: 'z', lessonId: 'm')]),
      ],
    );

List<ExamQuestion> _bank(ExamSpec s) => [
      for (final u in s.units)
        for (final p in u.points)
          for (var i = 0; i < 3; i++)
            ExamQuestion(
                id: '${p.kpId}.$i', kpId: p.kpId, unitId: u.unitId, kind: 'choice',
                prompt: 'q', options: const ['A', 'B'], answers: const ['A']),
    ];

void main() {
  final spec = _spec();
  final bank = _bank(spec);
  final storage = InMemoryProgressStorage();
  final user = UserId('zz');
  WeakPointStore weak() => WeakPointStore(storage: storage, subject: SubjectCode.math, userId: user, bookId: 'pep-g3a');
  ExamHistoryStore hist() => ExamHistoryStore(storage: storage, subject: SubjectCode.math, userId: user);

  test('练习里标记为还需再练的点，下一次单元考一定抽到（任意种子）', () async {
    await weak().markPractice(['b7', 'b11']);
    final h = await buildExamComposeHistory(history: hist(), weak: weak(), scopes: [ExamScope.unit('u01')]);
    for (var seed = 0; seed < 40; seed++) {
      final p = composeExam(spec: spec, scope: ExamScope.unit('u01'), bank: bank, seed: seed, history: h);
      final tested = {for (final q in p.questions) ...q.kpIds};
      expect(tested, containsAll(['b7', 'b11']), reason: 'seed $seed');
    }
    // 对照：没标记时，识记点不是每次都抽到。
    final none = ExamComposeHistory();
    final miss = [
      for (var seed = 0; seed < 40; seed++)
        !{for (final q in composeExam(spec: spec, scope: ExamScope.unit('u01'), bank: bank, seed: seed, history: none).questions) ...q.kpIds}
            .contains('b7'),
    ];
    expect(miss.any((m) => m), isTrue);
  });

  test('考试答错的点记为还需再练（练习、复习可显示），答对后移出；练习掌握后也移出', () async {
    final p = composeExam(spec: spec, scope: ExamScope.unit('u01'), bank: bank, seed: 3);
    // 全部答错。
    final r = scoreExam(p, {}, spec.defaults);
    await weak().recordExam(r);
    final w = weak();
    final wrongKp = r.perKp.first.kpId;
    expect(await w.needsPractice(wrongKp), isTrue);
    expect(await w.labelOf(wrongKp), '还需再练');
    expect(await w.labelOf('不存在'), isNull);
    // 全对：移出。
    final ok = scoreExam(p, {for (final q in p.questions) q.id: ['A']}, spec.defaults);
    await w.recordExam(ok);
    expect(await w.needsPractice(wrongKp), isFalse);
    // 练习掌握后移出。
    await w.markPractice(['b2']);
    await w.clear(['b2']);
    expect(await w.needsPractice('b2'), isFalse);
  });

  test('按册隔离：三上的记录不影响三下', () async {
    await weak().markPractice(['c1']);
    final other = WeakPointStore(storage: storage, subject: SubjectCode.math, userId: user, bookId: 'pep-g3b');
    expect(await other.all(), isEmpty);
  });
}
