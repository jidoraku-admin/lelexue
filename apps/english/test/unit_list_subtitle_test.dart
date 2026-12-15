import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// EN-T-236：单元列表不再显示内部说明。
void main() {
  testWidgets('单元列表不显示内部说明', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: UnitListPage()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('词表待核对'), findsNothing);
    expect(find.textContaining('内部试玩'), findsNothing);
  });
}
