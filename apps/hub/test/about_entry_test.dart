import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/login_widgets.dart';
import 'package:shared/about/about_credits_page.dart';

class _C implements AuthClient {
  @override
  Future<AuthSession> login({required String type, required String loginName, required String password}) =>
      throw const AuthException('x');
  @override
  Future<void> logout(String t) async {}
  @override
  Future<AuthSession> refresh(String t) async => throw const AuthException('invalid_session');
}

void main() {
  testWidgets('未登录：「我」里可进入关于/版权页', (tester) async {
    final auth = AuthController(_C());
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Row(children: [HubAccountActions(auth: auth)])),
    ));
    await tester.tap(find.byKey(const Key('me-entry')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('about-entry')));
    await tester.pumpAndSettle();
    expect(find.byType(AboutCreditsPage), findsOneWidget);
    expect(find.text('关于 · 版权与致谢'), findsOneWidget);
    expect(find.byKey(const Key('about-subject-共通')), findsOneWidget);
    expect(find.text('版本 dev'), findsOneWidget);
  });
}
