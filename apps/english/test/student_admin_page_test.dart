import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/student_accounts.dart';
import 'package:lelexue_english/domain/student_identity.dart';
import 'package:lelexue_english/ui/student_admin_page.dart';
import 'package:material_ui/material_ui.dart';

class _Parent implements StudentIdentity {
  @override
  String? get userId => 'p1';
}

StudentAdminService _svc(AdminResponse r, {List<String>? calls}) =>
    StudentAdminService(
      parent: _Parent(),
      create: (p, s, n, pw) async {
        calls?.add('create:$s:$n');
        return r;
      },
      reset: (p, s, pw) async {
        calls?.add('reset:$s');
        return const AdminResponse(status: 200);
      },
    );

Widget _app(StudentAdminService s, {void Function(String)? created}) =>
    MaterialApp(
      home: StudentAdminPage(
        service: s,
        newStudentId: () => 'sid1',
        onCreated: created,
      ),
    );

Future<void> _fill(WidgetTester t, String name, String pw) async {
  await t.enterText(find.byKey(const Key('studentAdminName')), name);
  await t.enterText(find.byKey(const Key('studentAdminPassword')), pw);
}

void main() {
  testWidgets('创建成功后回调并可重置口令', (t) async {
    final calls = <String>[];
    String? got;
    await t.pumpWidget(
      _app(
        _svc(const AdminResponse(status: 201, userId: 'sid1'), calls: calls),
        created: (id) => got = id,
      ),
    );
    await _fill(t, 'lele01', 'abc123');
    await t.tap(find.byKey(const Key('studentAdminCreate')));
    await t.pumpAndSettle();
    expect(find.text('学生账号已创建'), findsOneWidget);
    expect(got, 'sid1');
    await t.tap(find.byKey(const Key('studentAdminReset')));
    await t.pumpAndSettle();
    expect(find.text('口令已重置'), findsOneWidget);
    expect(calls, ['create:sid1:lele01', 'reset:sid1']);
  });

  testWidgets('登录名重复：提示换一个', (t) async {
    await t.pumpWidget(
      _app(_svc(const AdminResponse(status: 409, error: 'login_name_taken'))),
    );
    await _fill(t, 'lele01', 'abc123');
    await t.tap(find.byKey(const Key('studentAdminCreate')));
    await t.pumpAndSettle();
    expect(find.text('这个登录名已被使用，请换一个'), findsOneWidget);
  });

  testWidgets('登录名不合法：本地拦截，不发请求', (t) async {
    final calls = <String>[];
    await t.pumpWidget(
      _app(_svc(const AdminResponse(status: 201, userId: 'x'), calls: calls)),
    );
    await _fill(t, 'ab', 'abc123');
    await t.tap(find.byKey(const Key('studentAdminCreate')));
    await t.pumpAndSettle();
    expect(calls, isEmpty);
    expect(find.textContaining('4–16'), findsOneWidget);
  });

  testWidgets('未创建时重置口令给出提示', (t) async {
    await t.pumpWidget(_app(_svc(const AdminResponse(status: 201))));
    await t.tap(find.byKey(const Key('studentAdminReset')));
    await t.pumpAndSettle();
    expect(find.text('请先创建学生账号'), findsOneWidget);
  });
}
