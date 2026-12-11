import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/parent_login.dart';
import 'package:lelexue_english/ui/parent_login_page.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(ParentLoginController? Function() f) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (c) => TextButton(
        key: const Key('go'),
        onPressed: () => openParentLogin(c, controllerFactory: f),
        child: const Text('go'),
      ),
    ),
  ),
);

void main() {
  testWidgets('未配置服务地址：只提示，不进登录页', (t) async {
    await t.pumpWidget(_host(() => null));
    await t.tap(find.byKey(const Key('go')));
    await t.pump();
    expect(find.text('家长登录暂未开放'), findsOneWidget);
    expect(find.byType(ParentLoginPage), findsNothing);
  });

  testWidgets('已配置：进入登录页，成功后返回', (t) async {
    final c = ParentLoginController(
      (n, p) async =>
          const LoginResponse(status: 200, userId: 'u1', kind: 'PARENT'),
    );
    await t.pumpWidget(_host(() => c));
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    expect(find.byType(ParentLoginPage), findsOneWidget);
    await t.enterText(find.byKey(const Key('parentLoginName')), 'parent01');
    await t.enterText(find.byKey(const Key('parentLoginPassword')), 'pass1234');
    await t.tap(find.byKey(const Key('parentLoginSubmit')));
    await t.pumpAndSettle();
    expect(find.byType(ParentLoginPage), findsNothing);
  });
}
