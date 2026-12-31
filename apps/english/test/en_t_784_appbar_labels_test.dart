import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// EN-T-784：宽屏（1905×840）首页右上角图标旁的文字要完整显示在标题栏里，不被裁掉。
void main() {
  testWidgets('首页顶栏：只有「我」，菜单里入口齐全', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1905, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: UnitListPage()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    // 页头只留一个「我」，其余入口收在菜单里（与 hub 顶栏同款），宽屏窄屏一致。
    expect(find.byKey(const Key('me-menu')), findsOneWidget);
    expect(find.text('家长登录'), findsNothing);
    tester
        .state<PopupMenuButtonState<String>>(find.byKey(const Key('me-menu')))
        .showButtonMenu();
    await tester.pumpAndSettle();
    final screen = tester.view.physicalSize;
    for (final label in ['家长登录', '学生登录', '账号管理', '学习情况', '隐私政策', '用户协议']) {
      final r = tester.getRect(find.text(label));
      expect(r.bottom, lessThanOrEqualTo(screen.height), reason: label);
    }
    expect(tester.takeException(), isNull);
  });
}
