import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/ui_kit.dart';

const _spec = ExamSpec(
  editionId: 't', volume: 'a', midtermUnitIds: ['u01'],
  units: [
    ExamUnit(unitId: 'u01', title: '一', points: [
      ExamKnowledgePoint(kpId: 'k1', name: '毫米', lessonId: 'l1'),
      ExamKnowledgePoint(kpId: 'k2', name: '分米', lessonId: 'l2'),
    ]),
  ],
  defaults: ExamDefaults(unitCount: 4),
);

List<ExamQuestion> _bank() => [
      for (final k in ['k1', 'k2'])
        for (var i = 0; i < 6; i++)
          ExamQuestion(
            id: '$k.$i', kpId: k, unitId: 'u01', kind: 'choice', prompt: '$k 题$i',
            options: const ['A', 'B', 'C'], answers: const ['A'], explanation: '选 A',
            params: {'audio': 'audio/$k.wav'},
          ),
    ];

void main() {
  test('parseExamItems：额外知识点、params 保留；坏题跳过', () {
    const json = '''{"items":[
{"id":"a","unit":"u01","knowledgePoints":["k1","k2"],"stem":{"text":"题"},"options":[{"text":"x"},{"text":"y"}],"answer":{"kind":"choice","index":1},"params":{"examPool":true,"audio":"a.wav"},"explanation":{"text":"讲解"}},
{"id":"b","unit":"u01","knowledgePoints":["k1"],"stem":{"text":"题"},"options":[{"text":"x"},{"text":"y"}],"answer":{"kind":"choice","index":5}},
{"id":"c","unit":"u01","knowledgePoints":[],"stem":{"text":"题"},"options":[{"text":"x"},{"text":"y"}],"answer":{"kind":"choice","index":0}}]}''';
    final qs = parseExamItems(json);
    expect(qs.map((q) => q.id), ['a']);
    expect(qs.single.extraKpIds, ['k2']);
    expect(qs.single.answers, ['y']);
    expect(qs.single.examPool, isTrue);
    expect(qs.single.params['audio'], 'a.wav');
    expect(parseExamItems('不是 json'), isEmpty);
  });

  test('loadExamBank：缺文件跳过、重复 id 只留一道', () async {
    const one = '{"items":[{"id":"a","unit":"u01","knowledgePoints":["k1"],"stem":{"text":"题"},"options":[{"text":"x"},{"text":"y"}],"answer":{"kind":"choice","index":0}}]}';
    final bank = await loadExamBank(['f1', 'missing', 'f2'], (f) async {
      if (f == 'missing') throw Exception('无此文件');
      return one;
    });
    expect(bank.length, 1);
  });

  testWidgets('入口页拿到本场范围内的题型分布（只算范围内的单元）', (t) async {
    t.view.physicalSize = const Size(390, 1200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final bank = [
      ..._bank(),
      const ExamQuestion(
        id: 'x.0', kpId: 'k1', unitId: 'u99', kind: 'fill', prompt: '范围外',
        options: [], answers: ['1'], explanation: '',
      ),
      const ExamQuestion(
        id: 'k1.fill', kpId: 'k1', unitId: 'u01', kind: 'fill', prompt: '填空',
        options: [], answers: ['1'], explanation: '',
      ),
    ];
    await t.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: ExamFlow(
        subject: SubjectCode.physics,
        scope: ExamScope.unit('u01'),
        title: '第一单元',
        spec: _spec,
        bank: bank,
        userId: UserId('u1'),
        storage: InMemoryProgressStorage(),
        readiness: const ExamReadiness(ready: true, remainingLessons: 0),
        onStudyLesson: (_) {},
        onExit: () {},
      ),
    ));
    await t.pumpAndSettle();
    final intro = t.widget<ExamIntroPage>(find.byType(ExamIntroPage));
    expect(intro.kindCounts, {'choice': 12, 'fill': 1});
  });

  testWidgets('整场：入口 → 作答 → 交卷 → 结果；错的点登记「还需再练」，成绩按册存', (t) async {
    t.view.physicalSize = const Size(390, 1200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final storage = InMemoryProgressStorage();
    final user = UserId('u1');
    var studied = '';
    var exited = false;
    var figures = 0;
    await t.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: ExamFlow(
        subject: SubjectCode.physics,
        scope: ExamScope.unit('u01'),
        title: '第一单元',
        spec: _spec,
        bank: _bank(),
        userId: user,
        storage: storage,
        readiness: const ExamReadiness(ready: false, remainingLessons: 1),
        figureBuilder: (c, q) {
          figures++;
          return q.params['audio'] == null ? null : const SizedBox(key: Key('fig'), height: 4);
        },
        onStudyLesson: (l) => studied = l,
        onExit: () => exited = true,
      ),
    ));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-not-ready')), findsOneWidget); // 没学完只提示，不锁
    await t.tap(find.byKey(const Key('exam-start')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('fig')), findsOneWidget);
    // 全部答 B（错），交卷。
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
    expect(figures, greaterThan(0));

    final weak = WeakPointStore(storage: storage, subject: SubjectCode.physics, userId: user, bookId: _spec.bookId);
    expect(await weak.all(), isNotEmpty);
    expect(await weak.labelOf((await weak.all()).first), '还需再练');
    final hist = ExamHistoryStore(storage: storage, subject: SubjectCode.physics, userId: user, bookId: _spec.bookId);
    expect((await hist.load(ExamScope.unit('u01'))).latest, isNotNull);

    await t.tap(find.byKey(const Key('exam-exit')));
    expect(exited, isTrue);
    expect(studied, '');
  });
}
