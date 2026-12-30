import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// EN-T-784：宽屏（1905×840）首页右上角图标旁的文字要完整显示在标题栏里，不被裁掉。
void main() {
  testWidgets('宽屏首页顶栏：图标文字都在标题栏内，没有溢出', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1905, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: UnitListPage()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    final bar = tester.getRect(find.byType(AppBar));
    for (final label in ['家长登录', '学生登录', '账号管理', '学习情况', '隐私协议']) {
      final r = tester.getRect(find.text(label));
      expect(r.bottom, lessThanOrEqualTo(bar.bottom), reason: label);
      expect(r.right, lessThanOrEqualTo(bar.right), reason: label);
    }
    expect(tester.takeException(), isNull);
  });
}
