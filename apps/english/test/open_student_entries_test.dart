import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/parent_login.dart';
import 'package:lelexue_english/domain/student_accounts.dart';
import 'package:lelexue_english/ui/parent_login_page.dart';
import 'package:lelexue_english/ui/student_admin_page.dart';
import 'package:lelexue_english/ui/student_login_page.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(void Function(BuildContext) go) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (c) => TextButton(
        key: const Key('go'),
        onPressed: () => go(c),
        child: const Text('go'),
      ),
    ),
  ),
);

void main() {
  testWidgets('学生登录：未配置只提示', (t) async {
    await t.pumpWidget(
      _host((c) => openStudentLogin(c, controllerFactory: (_) => null)),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pump();
    expect(find.text('学生登录暂未开放'), findsOneWidget);
    expect(find.byType(StudentLoginPage), findsNothing);
  });

  testWidgets('学生登录：2027-01-02 前开关关闭', (t) async {
    bool? seen;
    await t.pumpWidget(
      _host(
        (c) => openStudentLogin(
          c,
          now: DateTime(2026, 12, 12),
          controllerFactory: (e) {
            seen = e;
            return StudentLoginController(
              (n, p) async => throw StateError('不应发请求'),
              enabled: e,
            );
          },
        ),
      ),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    expect(seen, false);
    expect(find.byKey(const Key('studentLoginClosed')), findsOneWidget);
  });

  testWidgets('学生登录：2027-01-02 起开关开启', (t) async {
    bool? seen;
    await t.pumpWidget(
      _host(
        (c) => openStudentLogin(
          c,
          now: DateTime(2027, 1, 2),
          controllerFactory: (e) {
            seen = e;
            return StudentLoginController(
              (n, p) async => const LoginResponse(status: 401),
              enabled: e,
            );
          },
        ),
      ),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    expect(seen, true);
    expect(find.byKey(const Key('studentLoginClosed')), findsNothing);
    expect(find.byType(StudentLoginPage), findsOneWidget);
  });

  testWidgets('学生账号管理：未配置只提示', (t) async {
    await t.pumpWidget(
      _host((c) => openStudentAdmin(c, controllerFactory: () => null)),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pump();
    expect(find.text('学生账号管理暂未开放'), findsOneWidget);
    expect(find.byType(ParentLoginPage), findsNothing);
  });

  testWidgets('学生账号管理：家长登录成功后进入管理页', (t) async {
    final c = ParentLoginController(
      (n, p) async =>
          const LoginResponse(status: 200, userId: 'p1', kind: 'PARENT'),
    );
    await t.pumpWidget(
      _host(
        (ctx) => openStudentAdmin(
          ctx,
          controllerFactory: () => c,
          serviceFactory: (p) => StudentAdminService(
            parent: p,
            create: (a, b, d, e) async => throw StateError('x'),
            reset: (a, b, d) async => throw StateError('x'),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('parentLoginName')), 'parent01');
    await t.enterText(find.byKey(const Key('parentLoginPassword')), 'pass1234');
    await t.tap(find.byKey(const Key('parentLoginSubmit')));
    await t.pumpAndSettle();
    expect(find.byType(StudentAdminPage), findsOneWidget);
  });
}
