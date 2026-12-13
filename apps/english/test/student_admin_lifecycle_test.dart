import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/account_lifecycle.dart';
import 'package:lelexue_english/domain/student_accounts.dart';
import 'package:lelexue_english/domain/student_identity.dart';
import 'package:lelexue_english/ui/student_admin_page.dart';
import 'package:material_ui/material_ui.dart';

class _Parent implements StudentIdentity {
  @override
  String? get userId => 'p1';
}

Future<void> _open(
  WidgetTester t,
  List<String> calls,
  List<String> wiped,
) async {
  final svc = StudentAdminService(
    parent: _Parent(),
    create: (p, s, n, pw) async =>
        const AdminResponse(status: 201, userId: 'sid1'),
    reset: (p, s, pw) async => const AdminResponse(status: 200),
  );
  final life = AccountLifecycleService(
    parentId: 'p1',
    transport: (p, s, a) async {
      calls.add('${a.name}:$s');
      return const AdminResponse(status: 200);
    },
    wipeLocal: (s) async => wiped.add(s),
  );
  await t.pumpWidget(
    MaterialApp(
      home: StudentAdminPage(
        service: svc,
        newStudentId: () => 'sid1',
        lifecycle: life,
      ),
    ),
  );
  await t.enterText(find.byKey(const Key('studentAdminName')), 'lele01');
  await t.enterText(find.byKey(const Key('studentAdminPassword')), 'abc123');
  await t.tap(find.byKey(const Key('studentAdminCreate')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('冻结与恢复调用服务', (t) async {
    final calls = <String>[];
    await _open(t, calls, []);
    await t.tap(find.byKey(const Key('studentAdminFreeze')));
    await t.pumpAndSettle();
    expect(find.text('账号已冻结'), findsOneWidget);
    await t.tap(find.byKey(const Key('studentAdminUnfreeze')));
    await t.pumpAndSettle();
    expect(calls, ['freeze:sid1', 'unfreeze:sid1']);
  });

  testWidgets('注销需输入登录名，不一致不注销', (t) async {
    final calls = <String>[];
    final wiped = <String>[];
    await _open(t, calls, wiped);
    await t.tap(find.byKey(const Key('studentAdminDelete')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('lifecycleConfirmName')), 'other');
    await t.tap(find.byKey(const Key('lifecycleConfirm')));
    await t.pumpAndSettle();
    expect(calls, isEmpty);
    expect(wiped, isEmpty);
    expect(find.text('输入的登录名不一致，未注销'), findsOneWidget);
  });

  testWidgets('注销确认后清除本机数据', (t) async {
    final calls = <String>[];
    final wiped = <String>[];
    await _open(t, calls, wiped);
    await t.tap(find.byKey(const Key('studentAdminDelete')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('lifecycleConfirmName')), 'LELE01');
    await t.tap(find.byKey(const Key('lifecycleConfirm')));
    await t.pumpAndSettle();
    expect(calls, ['delete:sid1']);
    expect(wiped, ['sid1']);
  });
}
