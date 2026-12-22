import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/mascot.dart';

class _NoAuth implements AuthClient {
  @override
  Future<AuthSession> refresh(String sessionToken) async =>
      throw const AuthException('invalid_session');

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async =>
      throw const AuthException('network');

  @override
  Future<void> logout(String sessionToken) async {}
}

/// S-58-c：首页与 404 按视觉 v2（ui-visual-v2.md §5.1、§5.6）。
void main() {
  for (final width in [390.0, 1200.0]) {
    testWidgets('首页 v2 在 $width 宽不溢出：标志、问候、渐变学科卡', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(HubApp(auth: AuthController(_NoAuth())));
      await tester.pump();
      expect(find.byType(LelexueLogo), findsOneWidget);
      expect(find.byKey(const Key('hub-greeting')), findsOneWidget);
      expect(find.byType(Mascot), findsWidgets);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SubjectGradientCard), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('404 页显示吉祥物与回首页按钮', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(HubApp(auth: AuthController(_NoAuth())));
    await tester.pump();
    Navigator.of(tester.element(find.byType(Scaffold).first))
        .pushNamed('/no-such-page');
    await tester.pumpAndSettle();
    expect(find.text('页面不存在'), findsOneWidget);
    expect(find.text('回首页'), findsOneWidget);
  });

  testWidgets('点「回首页」回到首页，且路由栈只剩首页', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(HubApp(auth: AuthController(_NoAuth())));
    await tester.pump();
    Navigator.of(tester.element(find.byType(Scaffold).first))
        .pushNamed('/no-such-page');
    await tester.pumpAndSettle();
    await tester.tap(find.text('回首页'));
    await tester.pumpAndSettle();
    expect(find.text('页面不存在'), findsNothing);
    expect(find.byKey(const Key('hub-greeting')), findsOneWidget);
  });
}
