// MA-106：角卡结算页有「再玩一组」按钮。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('角卡结算页显示再玩一组', (t) async {
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: AnglePracticePage(items: []))),
    );
    expect(find.text('再玩一组'), findsOneWidget);
  });
}
