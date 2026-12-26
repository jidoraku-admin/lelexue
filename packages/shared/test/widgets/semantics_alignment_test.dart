import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/answer_feedback.dart';
import 'package:shared/widgets/game_submit_button.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

/// S-76-d：语义框与可见控件位置一致（允许 2px 误差）。
void expectAligned(WidgetTester tester, Finder visible, Finder semanticsOwner) {
  final shown = tester.getRect(visible);
  final node = tester.getSemantics(semanticsOwner);
  var box = node.rect;
  for (SemanticsNode? n = node; n != null; n = n.parent) {
    if (n.parent != null && n.transform != null)
      box = MatrixUtils.transformRect(n.transform!, box);
  }
  final d = tester.view.devicePixelRatio;
  box = Rect.fromLTRB(box.left / d, box.top / d, box.right / d, box.bottom / d);
  expect((box.top - shown.top).abs(), lessThan(2), reason: '纵向对齐');
  expect((box.bottom - shown.bottom).abs(), lessThan(2), reason: '纵向对齐');
  expect((box.left - shown.left).abs(), lessThan(2), reason: '横向对齐');
  expect((box.right - shown.right).abs(), lessThan(2), reason: '横向对齐');
}

void main() {
  testWidgets('结算页「下一步」「回到课」在语义树里且框与按钮一致', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        SettlementPanel(
          firstTryCorrect: 4,
          total: 6,
          onNext: () {},
          onBackToLesson: () {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('下一步'), findsOneWidget);
    expect(find.bySemanticsLabel('回到课'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('一次答对 4 / 6 题')), findsOneWidget);
    expectAligned(
      tester,
      find.byType(LxButton).first,
      find.bySemanticsLabel('下一步'),
    );
    expectAligned(
      tester,
      find.byType(LxButton).last,
      find.bySemanticsLabel('回到课'),
    );
    h.dispose();
  });

  testWidgets('答题反馈进语义树并是 liveRegion', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(const AnswerFeedback(correct: false, why: '因为冰熔化吸热')),
    );
    final n = tester.getSemantics(find.bySemanticsLabel('再想想。因为冰熔化吸热'));
    expect(n.flagsCollection.isLiveRegion, isTrue);
    h.dispose();
  });

  testWidgets('底部反馈面板是 liveRegion，「我知道了」框与按钮一致', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        Align(
          alignment: Alignment.bottomCenter,
          child: FeedbackSheet.explain(message: '冰熔化要吸热', onContinue: () {}),
        ),
      ),
    );
    final n = tester.getSemantics(find.bySemanticsLabel(RegExp('我们一起看看')));
    expect(n.flagsCollection.isLiveRegion, isTrue);
    expect(n.label, contains('冰熔化要吸热'));
    expectAligned(
      tester,
      find.byKey(const Key('feedback-continue')),
      find.bySemanticsLabel('我知道了'),
    );
    h.dispose();
  });

  testWidgets('游戏「检查」按钮在语义树里且框与按钮一致', (tester) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        Align(
          alignment: Alignment.bottomCenter,
          child: GameSubmitButton(label: '检查', onPressed: () {}),
        ),
      ),
    );
    expectAligned(
      tester,
      find.byType(GameSubmitButton),
      find.bySemanticsLabel('检查'),
    );
    h.dispose();
  });
}
