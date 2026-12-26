import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/mascot.dart';
import 'package:shared/widgets/settlement_panel.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  test('星级随首次正确率变化，3/6 不再给三星', () {
    expect(settlementStars(6, 6), 3);
    expect(settlementStars(5, 6), 2);
    expect(settlementStars(3, 6), 1);
    expect(settlementStars(1, 6), 0);
    expect(settlementStars(0, 0), 0);
    expect(settlementStars(9, 6), 3);
  });

  test('乐乐表情随星级', () {
    expect(settlementPose(3), MascotPose.happy);
    expect(settlementPose(2), MascotPose.cheer);
    expect(settlementPose(0), MascotPose.think);
  });

  testWidgets('显示乐乐、星级、成绩、奖励与三个按钮并可点击', (tester) async {
    var next = 0, replay = 0, back = 0;
    await tester.pumpWidget(
      _wrap(
        SettlementPanel(
          firstTryCorrect: 3,
          total: 6,
          rewardText: '获得古籍《论语》',
          onNext: () => next++,
          onReplay: () => replay++,
          onBackToLesson: () => back++,
        ),
      ),
    );
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.bySemanticsLabel('1 星'), findsOneWidget);
    expect(find.text('一次答对 3 / 6 题'), findsOneWidget);
    expect(find.text('获得古籍《论语》'), findsOneWidget);
    expect(find.byType(LxButton), findsNWidgets(3));
    await tester.tap(find.text('下一步'));
    await tester.tap(find.text('再玩一组'));
    await tester.ensureVisible(find.text('回到课'));
    await tester.tap(find.text('回到课'));
    expect([next, replay, back], [1, 1, 1]);
  });

  testWidgets('无奖励、无回调时不显示对应部分', (tester) async {
    await tester.pumpWidget(
      _wrap(const SettlementPanel(firstTryCorrect: 6, total: 6)),
    );
    expect(find.byType(LxButton), findsNothing);
    expect(find.text('太棒了！'), findsOneWidget);
  });
  testWidgets('窄屏小高度下三个按钮加奖励也不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _wrap(
        SettlementPanel(
          firstTryCorrect: 2,
          total: 6,
          rewardText: '经验 +20',
          onNext: () {},
          onReplay: () {},
          onBackToLesson: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('各星级标题与乐乐表情对应，不出现内部字样', (tester) async {
    const cases = {
      (6, 6): ('太棒了！', MascotPose.happy),
      (4, 6): ('做得不错！', MascotPose.cheer),
      (2, 6): ('再练一练就更好了', MascotPose.think),
      (0, 6): ('别灰心，再来一次', MascotPose.think),
    };
    for (final e in cases.entries) {
      await tester.pumpWidget(
        _wrap(SettlementPanel(firstTryCorrect: e.key.$1, total: e.key.$2)),
      );
      expect(find.text(e.value.$1), findsOneWidget);
      expect(tester.widget<Mascot>(find.byType(Mascot)).pose, e.value.$2);
      expect(find.textContaining(RegExp(r'S-\d|WBS|#\d')), findsNothing);
    }
  });

  testWidgets('这一局学到了什么：列出知识点，点开看讲解，再点收起', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SettlementPanel(
          firstTryCorrect: 4,
          total: 6,
          learned: [
            SettlementLearnedItem(title: '一般现在时', explanation: '经常做的事用动词原形。'),
            SettlementLearnedItem(title: '第三人称单数', explanation: '动词后加 s。'),
          ],
        ),
      ),
    );
    expect(find.text('这一局学到了什么'), findsOneWidget);
    expect(find.text('一般现在时'), findsOneWidget);
    expect(find.text('第三人称单数'), findsOneWidget);
    expect(find.text('经常做的事用动词原形。'), findsNothing);
    await tester.tap(find.text('一般现在时'));
    await tester.pump();
    expect(find.text('经常做的事用动词原形。'), findsOneWidget);
    expect(find.text('动词后加 s。'), findsNothing);
    await tester.tap(find.text('一般现在时'));
    await tester.pump();
    expect(find.text('经常做的事用动词原形。'), findsNothing);
  });

  testWidgets('知识点条目在语义树里是可展开的按钮（S-76-d）', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        const SettlementPanel(
          firstTryCorrect: 4,
          total: 6,
          learned: [
            SettlementLearnedItem(title: '一般现在时', explanation: '经常做的事用动词原形。'),
          ],
        ),
      ),
    );
    final node = tester.getSemantics(find.text('一般现在时'));
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.flagsCollection.isExpanded, Tristate.isFalse);
    await tester.tap(find.text('一般现在时'));
    await tester.pump();
    expect(
      tester.getSemantics(find.text('一般现在时')).flagsCollection.isExpanded,
      Tristate.isTrue,
    );
    handle.dispose();
  });

  testWidgets('没有知识点时不显示该区块', (tester) async {
    await tester.pumpWidget(
      _wrap(const SettlementPanel(firstTryCorrect: 6, total: 6)),
    );
    expect(find.text('这一局学到了什么'), findsNothing);
  });
}
