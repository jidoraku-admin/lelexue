import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('走到结算页能看到乐乐、星级、下一步，并可点开学到了什么', (tester) async {
    var next = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicsSettlement(
            results: const [true, true, false, true],
            learned: const [
              SettlementLearnedItem(title: '升华', explanation: '固态直接变成气态。'),
            ],
            onNext: () => next++,
            onBackToLesson: () {},
          ),
        ),
      ),
    );
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('一次答对 3 / 4 题'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    await tester.tap(find.text('下一步'));
    expect(next, 1);
    await tester.tap(find.text('升华'));
    await tester.pump();
    expect(find.text('固态直接变成气态。'), findsOneWidget);
  });

  Future<void> pumpZero(WidgetTester tester, {bool? completed}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: completed == null
              ? const PhysicsSettlement(results: [false, false])
              : PhysicsSettlement(
                  results: const [false, false],
                  completed: completed,
                ),
        ),
      ),
    );
  }

  testWidgets('PH-IN-149 做完但 0 星：默认标题是肯定语，不出现「别灰心」', (tester) async {
    await pumpZero(tester);
    expect(find.text('这一关还没过，再试一次'), findsOneWidget);
    expect(find.text('别灰心，再来一次'), findsNothing);
  });

  testWidgets('PH-IN-149 没做成（completed:false）才出现「别灰心」', (tester) async {
    await pumpZero(tester, completed: false);
    expect(find.text('别灰心，再来一次'), findsOneWidget);
    expect(find.text('调整之后做成了'), findsNothing);
  });
}
