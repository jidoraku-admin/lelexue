// MA-46-b：学习关数据解析、完成状态、播放器与课页「先学后练」门槛。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/learn/learn_store.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

const _unitJson = '''
{"source":"测试","authored_by":"human","lessons":[
 {"lessonId":"math.g3.v1.u01.l01","screens":[
  {"type":"scene","text":"视视想从两个位置看方块。"},
  {"type":"demo","text":"摆一摆。","demoKind":"blocks"},
  {"type":"check","check":{"stem":"2+2=?","options":["3","4"],"answer":1,"replayScreen":1}},
  {"type":"keypoints","keyPoints":["换位置看，形状不同","先数层再数列"]}]},
 {"lessonId":"bad","screens":[{"type":"nope"}]}
]}''';

LearnLesson _lesson() => parseLearnUnit(_unitJson)['math.g3.v1.u01.l01']!;

void main() {
  test('解析：合法课保留，非法课跳过，非 JSON 返回空', () {
    final m = parseLearnUnit(_unitJson);
    expect(m.keys, ['math.g3.v1.u01.l01']);
    expect(m.values.first.screens.length, 4);
    expect(m.values.first.keyPoints.length, 2);
    expect(parseLearnUnit('不是json'), isEmpty);
    expect(lessonIdOf(2, 7), 'math.g3.v1.u02.l07');
  });

  test('完成状态：写入后重新读取仍在', () async {
    final storage = InMemoryProgressStorage();
    final a = LearnStore(storage, UserId('u1'));
    await a.markDone('math.g3.v1.u01.l01');
    final b = LearnStore(storage, UserId('u1'));
    await b.load();
    expect(b.isDone('math.g3.v1.u01.l01'), isTrue);
    expect(b.isDone('math.g3.v1.u01.l02'), isFalse);
  });

  testWidgets('播放器：答错回到对应屏，答对后学完回调', (tester) async {
    var finished = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LearnPage(
          lesson: _lesson(),
          title: '观察',
          onFinished: () => finished++,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-screen-check')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-option-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-check-hint')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-replay')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-screen-demo')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learn-option-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    expect(find.text('• 换位置看，形状不同'), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    expect(finished, 1);
  });

  Future<LessonCatalog> catalog() => LessonCatalog.load(
    1,
    (unit, kind) async => kind == LessonStepKind.observe
        ? '{"items":[{"knowledgePoint":"math.g3.v1.u01.k001"}]}'
        : null,
  );

  testWidgets('课页：首次未学时练习先去学，学完后开放；全开开关不拦', (tester) async {
    final cat = await catalog();
    final done = <String>{};
    var opened = 0;
    Widget page({bool unlockAll = false}) => MaterialApp(
      home: LessonStepsPage(
        lesson: mathLessonManifest.first,
        catalog: cat,
        openStep: (_, _, _) => opened++,
        learn: _lesson(),
        learnedIds: () => done,
        onLearned: done.add,
        unlockAll: unlockAll,
      ),
    );
    await tester.pumpWidget(page());
    expect(find.byKey(const Key('lesson-step-learn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-step-observe')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson-learn-first-toast')), findsOneWidget);
    expect(opened, 0);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lesson-step-learn')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('learn-next')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('learn-option-1')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('learn-next')));
      await tester.pumpAndSettle();
    }
    expect(done, {'math.g3.v1.u01.l01'});
    await tester.tap(find.byKey(const Key('lesson-step-observe')));
    await tester.pumpAndSettle();
    expect(opened, 1);

    done.clear();
    await tester.pumpWidget(page(unlockAll: true));
    await tester.tap(find.byKey(const Key('lesson-step-observe')));
    await tester.pumpAndSettle();
    expect(opened, 2);
  });
}
