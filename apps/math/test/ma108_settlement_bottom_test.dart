// MA-108：结算页「下一步」固定在底部，休息提示在其上方、不遮挡。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';

void main() {
  testWidgets('长内容时「下一步」仍在屏内，提示在按钮上方', (tester) async {
    tester.view.physicalSize = const Size(400, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            onNext: () {},
            isLast: false,
            child: mathSettlement(
              prefix: 't',
              tracker: MasteryTracker(),
              firstTryCorrect: 1,
              total: 3,
              learned: [
                for (var i = 0; i < 8; i++)
                  SettlementLearnedItem(title: '题$i', explanation: '提示$i'),
              ],
            ),
          ),
        ),
      ),
    );
    final next = tester.getRect(find.byKey(const Key('math-settlement-next')));
    final tip = tester.getRect(find.byKey(const Key('math-rest-tip')));
    expect(next.bottom, lessThanOrEqualTo(640));
    expect(tip.bottom, lessThanOrEqualTo(next.top));
  });
}
