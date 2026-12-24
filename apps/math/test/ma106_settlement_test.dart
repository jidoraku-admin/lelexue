// MA-106：数学玩法过关页走到结算页，能看到乐乐、星级、回到课，学到的内容可点开。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('结算页有乐乐、星级、回到课、休息提示，学到的内容可展开', (tester) async {
    final t = MasteryTracker()
      ..record('math.g3.v1.u01.k001', true)
      ..record('math.g3.v1.u01.k002', false);
    var back = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: mathSettlement(
            prefix: 'demo',
            tracker: t,
            learned: mathLearnedItems([
              (title: '题一', hint: '先看单位再比较'),
              (title: '题二', hint: null),
            ]),
            onBack: () => back++,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('demo-rest')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.textContaining('答对 1 / 2'), findsOneWidget);
    expect(find.textContaining('休息一下'), findsOneWidget);
    expect(find.text('题二'), findsNothing);
    await tester.tap(find.text('题一'));
    await tester.pumpAndSettle();
    expect(find.text('先看单位再比较'), findsOneWidget);
    await tester.tap(find.text('回到课'));
    expect(back, 1);
  });
}
