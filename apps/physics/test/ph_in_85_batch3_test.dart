// PH-IN-85 第三批重玩修补：小数取位、最后一题按钮「完成」、统一结算。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

void main() {
  testWidgets('匀速第 3 题：路程差显示 0.8，不出现浮点尾巴', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
          questions: [p3UniformQuestions[2]],
          source: p3PageSource,
        ),
      ),
    );
    for (var i = 1; i < p3UniformQuestions[2].cumulativeM.length; i++) {
      await tester.tap(find.byKey(Key('p3-seg-$i')));
      await tester.pump();
    }
    expect(find.textContaining('0.8'), findsWidgets);
    expect(find.textContaining('0.7999'), findsNothing);
  });

  testWidgets('最后一题答完，按钮写「完成」，点后进统一结算', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
          questions: [p3UniformQuestions.first],
          source: p3PageSource,
        ),
      ),
    );
    for (var i = 1; i < 4; i++) {
      await tester.tap(find.byKey(Key('p3-seg-$i')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('p3-uniform')));
    await tester.pump();
    expect(find.text('下一题'), findsNothing);
    await tester.ensureVisible(find.text('完成'));
    await tester.tap(find.text('完成'));
    await tester.pump();
    expect(find.byType(PhysicsSettlement), findsOneWidget);
  });
}
