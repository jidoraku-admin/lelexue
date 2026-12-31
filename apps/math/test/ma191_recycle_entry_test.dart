// MA-191：答错后回到课页，当场出现「错题回收小关」入口（无需其他重绘）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart' show ChoiceTile, PracticeOption;

import 'back_helper.dart';
import 'lesson_nav.dart';

void main() {
  mathAutoAdvanceDelay = null;
  mathGroupSize = null;

  testWidgets('答错一题后退回课页：错题回收入口当场出现', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: UserId('ma191'),
          playIsland1Intro: false,
          storage: InMemoryProgressStorage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('math-unit01')), 100);
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('math-lesson-1-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson-step-recycle')), findsNothing);
    await tapVisible(tester, find.byKey(const Key('lesson-step-observe')));
    await tester.pumpAndSettle();

    // 逐题点第一个选项，直到答错（讲解卡出现「我知道了」）。
    for (var i = 0; i < 5 && find.text('我知道了').evaluate().isEmpty; i++) {
      await tester.tap(
        find
            .byWidgetPredicate(
              (w) => (w is ChoiceTile || w is PracticeOption) && w.key.toString().contains('option-'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      if (find.text('我知道了').evaluate().isEmpty) {
        await tapNext(tester);
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('我知道了'), findsWidgets);

    await goBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson-step-recycle')), findsOneWidget);
    // 决定 0094：截图 = golden，证明答错后课页当场出现「错题回收小关」。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma191_recycle_after_wrong.png'),
    );
  });
  testWidgets('答错后「刷新」（重建入口、同一份存储）：错题回收入口仍在', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = InMemoryProgressStorage();
    Future<void> mount() async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: mathEntryForTest(
            userId: UserId('ma191'),
            playIsland1Intro: false,
            storage: storage,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('math-unit01')),
        100,
      );
      await tester.tap(find.byKey(const Key('math-unit01')));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('math-lesson-1-1')));
      await tester.pumpAndSettle();
    }

    await mount();
    await tapVisible(tester, find.byKey(const Key('lesson-step-observe')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 5 && find.text('我知道了').evaluate().isEmpty; i++) {
      await tester.tap(
        find
            .byWidgetPredicate(
              (w) => (w is ChoiceTile || w is PracticeOption) && w.key.toString().contains('option-'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      if (find.text('我知道了').evaluate().isEmpty) {
        await tapNext(tester);
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('我知道了'), findsWidgets);
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson-step-recycle')), findsOneWidget);

    // 刷新：整棵树换掉重建，只留存储。
    await tester.pumpWidget(const SizedBox());
    await mount();
    expect(find.byKey(const Key('lesson-step-recycle')), findsOneWidget);
  });
}
