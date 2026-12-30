// 课页顶部「学、练、闯」胶囊（共用 LessonPhaseTabs）：能点就切换、锁住提示、unlockAll、闯关页高亮闯。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

import 'lesson_nav.dart';

const _learnJson = '''
{"source":"测试","authored_by":"ai","unit":1,"lessons":[
 {"lessonId":"math.g3.v1.u01.l01","screens":[
  {"type":"scene","text":"视视的问题"},
  {"type":"keypoints","text":"本课要点","keyPoints":["要点甲","要点乙","要点丙"]}
 ]}
]}''';

Widget _app({required bool unlockAll}) => MaterialApp(
  home: mathEntryForTest(
    userId: UserId('tabs-test'),
    playIsland1Intro: false,
    unlockAllLessons: unlockAll,
    extraAssets: {'assets/pep/g3a/learn/unit01.json': _learnJson},
  ),
);

Future<void> _openLesson1(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('math-unit01')));
  await tester.pumpAndSettle();
  await tapVisible(tester, find.byKey(const Key('math-lesson-1-1')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

int _phase(WidgetTester tester) =>
    tester.widget<LessonScaffold>(find.byType(LessonScaffold).last).phase;

void main() {
  mathAutoAdvanceDelay = null;
  mathGroupSize = null;

  testWidgets('未学：学页里点锁住的「闯」出现还差什么的提示', (tester) async {
    await tester.pumpWidget(_app(unlockAll: false));
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    await _tap(tester, 'lesson-step-learn');
    expect(_phase(tester), 0);
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    await tester.pump();
    expect(find.text('先学一学，再练习，闯关就开了'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-phase-1')));
    await tester.pump();
    expect(find.text('先学一学这一课，练习就开了'), findsOneWidget);
  });

  testWidgets('unlockAll：练页点「学」半途先确认，确认后切到学；闯不上锁', (tester) async {
    await tester.pumpWidget(_app(unlockAll: true));
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    await _tap(tester, 'lesson-step-observe');
    expect(_phase(tester), 1);
    expect(find.byKey(const Key('lesson-phase-lock-2')), findsNothing);
    await _tap(tester, 'lesson-phase-0');
    expect(find.text('要离开吗？'), findsOneWidget);
    await _tap(tester, 'lesson-leave-stay');
    expect(_phase(tester), 1);
    await _tap(tester, 'lesson-phase-0');
    await _tap(tester, 'lesson-leave-ok');
    expect(find.byKey(const Key('learn-screen')), findsOneWidget);
    expect(_phase(tester), 0);
  });

  testWidgets('闯关页高亮「闯」', (tester) async {
    await tester.pumpWidget(_app(unlockAll: true));
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    await _tap(tester, 'lesson-step-challenge');
    await tester.ensureVisible(find.text('去闯关').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('去闯关').first);
    await tester.pumpAndSettle();
    final start = find.byWidgetPredicate(
      (w) => (w.key?.toString() ?? '').contains('challenge-start-'),
    );
    // 只有一关时（main #8765）点「闯」直接开始，没有「开始这一关」页。
    if (start.evaluate().isNotEmpty) {
      await tester.tap(start.first);
      await tester.pumpAndSettle();
    }
    expect(_phase(tester), 2);
  });

  testWidgets('unlockAll（测试站）：课列表、课页、学页、练页全程没有锁图标', (tester) async {
    Finder anyLock() => find.byWidgetPredicate(
      (w) =>
          w is Icon &&
          (w.icon == Icons.lock ||
              w.icon == Icons.lock_outline ||
              w.icon == Icons.lock_rounded),
    );
    await tester.pumpWidget(_app(unlockAll: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pumpAndSettle();
    // 课列表（含每课的学练闯小灯）：第 2、3 课不因为没学上一课而上锁。
    expect(anyLock(), findsNothing, reason: '课列表');
    await tapVisible(tester, find.byKey(const Key('math-lesson-1-1')));
    await tester.pumpAndSettle();
    expect(anyLock(), findsNothing, reason: '课页（学、练、闯入口）');
    await _tap(tester, 'lesson-step-learn');
    expect(find.byKey(const Key('learn-screen')), findsOneWidget);
    expect(anyLock(), findsNothing, reason: '学页胶囊条');
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsNothing);
    expect(find.byKey(const Key('lesson-phase-lock-2')), findsNothing);
  });

  testWidgets('没开 unlockAll：未学课的学页「练」「闯」带锁（对照）', (tester) async {
    await tester.pumpWidget(_app(unlockAll: false));
    await tester.pumpAndSettle();
    await _openLesson1(tester);
    await _tap(tester, 'lesson-step-learn');
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsOneWidget);
    expect(find.byKey(const Key('lesson-phase-lock-2')), findsOneWidget);
  });
}
