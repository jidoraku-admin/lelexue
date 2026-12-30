import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/exam.dart';
import 'package:shared/widgets/ui_kit.dart';

// 决定 0097：成绩页写清「这次没考到」，分部分时有「考下一部分」。
ExamSpec _spec() => ExamSpec(
      editionId: 't', volume: 'a', midtermUnitIds: const ['u01'],
      defaults: const ExamDefaults(unitCount: 3),
      units: [
        ExamUnit(unitId: 'u01', title: '一', points: [
          for (var k = 1; k <= 5; k++) ExamKnowledgePoint(kpId: 'k$k', name: '点$k', lessonId: 'l$k'),
          const ExamKnowledgePoint(kpId: 'k6', name: '了解点六', lessonId: 'l6', kpClass: ExamKpClass.c),
        ]),
        const ExamUnit(unitId: 'u02', title: '二', points: [ExamKnowledgePoint(kpId: 'k9', name: '千米', lessonId: 'l9')]),
      ],
    );

void main() {
  testWidgets('结果页：没考到的点单列，不算掌握；第 1 部分有「考下一部分」并能点到', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final spec = _spec();
    final bank = [
      for (var k = 1; k <= 6; k++)
        for (var i = 0; i < 2; i++)
          ExamQuestion(id: 'k$k.$i', kpId: 'k$k', unitId: 'u01', kind: 'choice', prompt: 'q', options: const ['A', 'B'], answers: const ['A']),
    ];
    final paper = composeExam(spec: spec, scope: ExamScope.unit('u01'), bank: bank, seed: 1, part: 0);
    expect(paper.partCount, 2);
    final result = scoreExam(paper, {for (final q in paper.questions) q.id: const ['A']}, spec.defaults);
    var next = false;
    await t.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: ExamResultPage(
        title: '一', spec: spec, paper: paper, result: result,
        onStudyLesson: (_) {}, onRetake: () {}, onRetakeWeak: (_) {}, onExit: () {},
        onNextPart: () => next = true,
      ),
    ));
    await t.pump();
    expect(find.text('第 1/2 部分'), findsOneWidget);
    final tested = {for (final k in result.perKp) k.kpId};
    final skipped = spec.units[0].points.where((p) => !tested.contains(p.kpId)).toList();
    expect(skipped, isNotEmpty);
    expect(find.byKey(const Key('exam-not-tested')), findsOneWidget);
    expect(find.textContaining('不算掌握'), findsOneWidget);
    for (final p in skipped) {
      expect(find.text('· ' + p.name, skipOffstage: false), findsOneWidget);
      expect(find.byKey(Key('exam-kp-' + p.kpId), skipOffstage: false), findsNothing, reason: '没考到的不显示成已掌握');
    }
    await t.scrollUntilVisible(find.byKey(const Key('exam-next-part')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('exam-next-part')));
    expect(next, isTrue);
  });
}
