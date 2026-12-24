// PH-IN-83：物理玩法过关页走到结算页，能看到乐乐、星级、回到课，学到的内容可点开。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/mastery/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('结算页有乐乐、星级、回到课，学到的内容可展开', (tester) async {
    var back = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: physicsSettlement(
            results: const [true, false],
            learned: const [
              SettlementLearnedItem(title: '转镜子引光', explanation: '反射角等于入射角'),
            ],
            onBack: () => back++,
          ),
        ),
      ),
    );
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.textContaining('答对 1 / 2'), findsOneWidget);
    await tester.tap(find.text('转镜子引光'));
    await tester.pumpAndSettle();
    expect(find.text('反射角等于入射角'), findsOneWidget);
    await tester.tap(find.text('回到课'));
    expect(back, 1);
  });
}
