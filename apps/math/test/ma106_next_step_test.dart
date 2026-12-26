// MA-106 重开补充二：结算页有「下一步」，按课流转到下一个练习；最后一个练习显示「完成，回到课」。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

Widget _host({
  required bool isLast,
  required VoidCallback onNext,
  VoidCallback? onBack,
}) {
  final t = MasteryTracker()..record('math.g3.v1.u01.k001', true);
  return MaterialApp(
    home: Scaffold(
      body: MathStepFlow(
        isLast: isLast,
        onNext: onNext,
        child: mathSettlement(prefix: 'demo', tracker: t, onBack: onBack),
      ),
    ),
  );
}

void main() {
  testWidgets('有后续练习时点「下一步」进入下一个练习', (tester) async {
    var next = 0;
    await tester.pumpWidget(_host(isLast: false, onNext: () => next++));
    await tester.tap(find.text('下一步'));
    expect(next, 1);
  });

  testWidgets('最后一个练习显示「完成，回到课」', (tester) async {
    var next = 0;
    await tester.pumpWidget(_host(isLast: true, onNext: () => next++));
    expect(find.text('下一步'), findsNothing);
    await tester.tap(find.text('完成，回到课'));
    expect(next, 1);
  });

  testWidgets('最后一步只有「完成，回到课」，不再多一个「回到课」', (tester) async {
    await tester.pumpWidget(_host(isLast: true, onNext: () {}, onBack: () {}));
    expect(find.text('完成，回到课'), findsOneWidget);
    expect(find.text('回到课'), findsNothing);
  });
}
