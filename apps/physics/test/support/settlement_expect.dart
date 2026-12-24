import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';

/// PH-IN-83：各已接入玩法走到结算页后，必须能看到乐乐、星级、下一步按钮。
void expectSettlementShown() {
  expect(find.byType(SettlementPanel), findsOneWidget);
  expect(find.byType(Mascot), findsOneWidget);
  expect(find.byType(LxStars), findsOneWidget);
  expect(
    find.descendant(
      of: find.byType(SettlementPanel),
      matching: find.byType(LxButton),
    ),
    findsWidgets,
  );
}
