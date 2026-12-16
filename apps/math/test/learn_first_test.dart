// MA-46-b：先学后练框架——课页第一步「学」、学完开放练习、知识卡册、答错回链、状态持久化。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'lesson_nav.dart';

const _learnJson = '''
{"source":"测试","authored_by":"ai","unit":1,"lessons":[
 {"lessonId":"math.g3.v1.u01.l01","screens":[
  {"type":"scene","text":"视视的问题"},
  {"type":"demo","demoKind":"blocks","text":"动手试"},
  {"type":"check","text":"小检查","check":{"stem":"从上面看正方体是什么？","options":["正方形","圆"],"answer":0,"replayScreen":0}},
  {"type":"keypoints","text":"本课要点","keyPoints":["要点甲","要点乙","要点丙"]}
 ]}
]}''';

Widget _app({
  required bool unlockAll,
  InMemoryProgressStorage? storage,
  UserId? user,
}) => MaterialApp(
  home: mathEntryForTest(
    userId: user ?? UserId('learn-test'),
    playIsland1Intro: false,
    unlockAllLessons: unlockAll,
    storage: storage,
    extraAssets: {'assets/learn/unit01.json': _learnJson},
  ),
);

Future<void> _openLesson1(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('math-unit01')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('math-lesson-1-1')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  test('学习数据解析：屏、小检查、要点；损坏返回空', () {
    final m = parseLearnUnit(_learnJson);
    final l = m['math.g3.v1.u01.l01']!;
    expect(l.screens.length, 4);
    expect(l.screens[2].check!.answer, 0);
    expect(l.keyPoints, ['要点甲', '要点乙', '要点丙']);
    expect(parseLearnUnit('不是 JSON'), isEmpty);
  });

  test('学习状态按用户存取，损坏时按空处理', () async {
    final storage = InMemoryProgressStorage();
    final repo = LearnStateRepository(storage, userId: UserId('u1'));
    expect(await repo.load(), isEmpty);
    expect(await repo.save({'a', 'b'}), isTrue);
    expect(await repo.load(), {'a', 'b'});
    expect(
      await LearnStateRepository(storage, userId: UserId('u2')).load(),
      isEmpty,
    );
  });

  testWidgets('课页第一步是「学」；首次未学时练习被拦，学完后开放', (tester) async {
    await tester.pumpWidget(_app(unlockAll: false));
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    final learnY = tester
        .getTopLeft(find.byKey(const Key('lesson-step-learn')))
        .dy;
    final obsY = tester
        .getTopLeft(find.byKey(const Key('lesson-step-observe')))
        .dy;
    expect(learnY, lessThan(obsY));
    // 未学：点练习只出提示，不进练习页。
    await _tap(tester, 'lesson-step-observe');
    expect(find.byKey(const Key('learn-first-toast')), findsOneWidget);
    // 学：scene → demo → check（答错回链）→ keypoints。
    await _tap(tester, 'lesson-step-learn');
    expect(find.text('视视的问题'), findsOneWidget);
    await _tap(tester, 'learn-next');
    await _tap(tester, 'learn-next');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('learn-next')))
          .onPressed,
      isNull,
    );
    await _tap(tester, 'learn-option-1');
    expect(find.byKey(const Key('learn-check-hint')), findsOneWidget);
    await _tap(tester, 'learn-replay');
    expect(find.text('视视的问题'), findsOneWidget);
    await _tap(tester, 'learn-next');
    await _tap(tester, 'learn-next');
    await _tap(tester, 'learn-option-0');
    expect(find.byKey(const Key('learn-check-ok')), findsOneWidget);
    await _tap(tester, 'learn-next');
    expect(find.text('• 要点乙'), findsOneWidget);
    await _tap(tester, 'learn-next');
    // 回到课页：已学完，练习可进入。
    expect(find.text('已学完，随时可以重看'), findsOneWidget);
    await _tap(tester, 'lesson-step-observe');
    expect(find.byKey(const Key('learn-first-toast')), findsNothing);
    expect(find.byKey(const Key('lesson-step-learn')), findsNothing);
  });

  testWidgets('LELEXUE_UNLOCK_ALL 不拦练习，「学」仍排第一', (tester) async {
    await tester.pumpWidget(_app(unlockAll: true));
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    expect(find.byKey(const Key('lesson-step-learn')), findsOneWidget);
    await _tap(tester, 'lesson-step-observe');
    expect(find.byKey(const Key('learn-first-toast')), findsNothing);
    expect(find.byKey(const Key('lesson-step-learn')), findsNothing);
  });

  testWidgets('练习页有「回到学习」，点开重看后返回练习页', (tester) async {
    await tester.pumpWidget(_app(unlockAll: true));
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    await _tap(tester, 'lesson-step-observe');
    expect(find.byKey(const Key('practice-back-to-learn')), findsOneWidget);
    await _tap(tester, 'practice-back-to-learn');
    expect(find.byKey(const Key('learn-screen')), findsOneWidget);
    expect(find.text('视视的问题'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-screen')), findsNothing);
    expect(find.byKey(const Key('practice-back-to-learn')), findsOneWidget);
  });

  testWidgets('学完收入知识卡册，重启后仍保留', (tester) async {
    final storage = InMemoryProgressStorage();
    final user = UserId('learn-persist');
    await tester.pumpWidget(
      _app(unlockAll: true, storage: storage, user: user),
    );
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    await _tap(tester, 'lesson-step-learn');
    await _tap(tester, 'learn-next');
    await _tap(tester, 'learn-next');
    await _tap(tester, 'learn-option-0');
    await _tap(tester, 'learn-next');
    await _tap(tester, 'learn-next');
    // 回到单元页看知识卡册。
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, 'knowledge-album');
    expect(find.text('• 要点甲'), findsOneWidget);
    // 重新进入（新 Entry，同一存储）。
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _app(unlockAll: true, storage: storage, user: user),
    );
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    expect(find.text('已学完，随时可以重看'), findsOneWidget);
  });

  testWidgets('练习答错出「回到学习」，点后进入学习页', (tester) async {
    await tester.pumpWidget(_app(unlockAll: true));
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    await _tap(tester, 'lesson-step-observe');
    // 题前可能先播概念动画，跳过。
    for (var i = 0; i < 4; i++) {
      final skip = find.byKey(const Key('concept-skip'));
      if (skip.evaluate().isEmpty) break;
      await _tap(tester, 'concept-skip');
    }
    expect(find.byKey(const Key('back-to-learn')), findsNothing);
    // 依次作答，直到出现答错反馈（答对则点「下一题」）。
    final options = find.byWidgetPredicate(
      (w) => w.key != null && '${w.key}'.contains("'option-"),
    );
    for (var q = 0; q < 6; q++) {
      if (find.byKey(const Key('back-to-learn')).evaluate().isNotEmpty) break;
      final f = options.at(0);
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
      if (find.byKey(const Key('back-to-learn')).evaluate().isNotEmpty) break;
      final next = find.text('下一题');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('back-to-learn')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('back-to-learn')));
    await _tap(tester, 'back-to-learn');
    expect(find.byKey(const Key('learn-progress')), findsOneWidget);
  });
}
