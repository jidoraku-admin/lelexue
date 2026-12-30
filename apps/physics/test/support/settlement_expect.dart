import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:shared/widgets/widgets.dart';

/// PH-IN-83：各已接入玩法走到结算页后，必须能看到乐乐、星级、下一步按钮。
void expectSettlementShown() {
  expect(
    find.byType(SettlementLayout).evaluate().length +
        find.byKey(const Key('physics-settlement-wide')).evaluate().length,
    1,
  );
  expect(find.byType(Mascot), findsOneWidget);
  expect(find.byType(LxStars), findsOneWidget);
  expect(
    find.descendant(
      // 按钮固定在共用底栏（LessonBottomBar），和结算主区一起在 PhysicsSettlement 里。
      of: find.byType(PhysicsSettlement),
      matching: find.byType(LxButton),
    ),
    findsWidgets,
  );
}
