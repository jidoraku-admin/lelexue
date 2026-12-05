import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/parent_login.dart';
import 'package:lelexue_english/domain/student_accounts.dart';
import 'package:lelexue_english/domain/student_identity.dart';

class _Id implements StudentIdentity {
  _Id(this.userId);
  @override
  final String? userId;
}

StudentAdminService svc(
  String? pid, {
  AdminResponse? create,
  AdminResponse? reset,
  List<List<Object?>>? calls,
}) => StudentAdminService(
  parent: _Id(pid),
  create: (p, s, l, pw) async {
    calls?.add([p, s, l, pw]);
    if (create == null) throw Exception('net');
    return create;
  },
  reset: (p, s, pw) async {
    if (reset == null) throw Exception('net');
    return reset;
  },
);

void main() {
  test('学生登录名：4–16 位小写字母数字，保留词不可用', () {
    expect(isStudentLoginName('Kid01'), isTrue);
    expect(isStudentLoginName('abc'), isFalse);
    expect(isStudentLoginName('a' * 17), isFalse);
    expect(isStudentLoginName('admin'), isFalse);
    expect(isStudentLoginName('TEST'), isFalse);
    expect(isStudentLoginName('kid_01'), isFalse);
  });

  test('学生口令：6–32 位且不等于登录名', () {
    expect(isStudentPassword('abc123', 'kid01'), isTrue);
    expect(isStudentPassword('12345', 'kid01'), isFalse);
    expect(isStudentPassword('kid01x', 'kid01x'), isFalse);
    expect(isStudentPassword('p' * 33, 'kid01'), isFalse);
  });

  test('家长创建学生：成功返回 userId，登录名规范化', () async {
    final calls = <List<Object?>>[];
    final o = await svc(
      'p1',
      create: const AdminResponse(status: 201, userId: 's1'),
      calls: calls,
    ).createStudent(studentId: 's1', loginName: 'Kid01', password: 'abc123');
    expect(o.ok, isTrue);
    expect(o.userId, 's1');
    expect(calls.single, ['p1', 's1', 'kid01', 'abc123']);
  });

  test('未登录家长、格式非法不发请求', () async {
    final calls = <List<Object?>>[];
    final a = await svc(
      'p1',
      calls: calls,
    ).createStudent(studentId: 's', loginName: 'admin');
    expect(a.error, StudentAdminError.badRequest);
    final b = await svc(
      null,
      calls: calls,
    ).createStudent(studentId: 's', loginName: 'kid01');
    expect(b.error, StudentAdminError.forbidden);
    expect(calls, isEmpty);
  });

  test('创建与重置的错误码映射、网络异常', () async {
    Future<StudentAdminError?> c(AdminResponse r) async => (await svc(
      'p1',
      create: r,
    ).createStudent(studentId: 's', loginName: 'kid01')).error;
    expect(
      await c(const AdminResponse(status: 409, error: 'login_name_taken')),
      StudentAdminError.loginNameTaken,
    );
    expect(
      await c(const AdminResponse(status: 409, error: 'no_seat')),
      StudentAdminError.noSeat,
    );
    expect(
      await c(const AdminResponse(status: 404, error: 'not_found')),
      StudentAdminError.notFound,
    );
    final n = await svc('p1').createStudent(studentId: 's', loginName: 'kid01');
    expect(n.error, StudentAdminError.network);
    final r = await svc('p1', reset: const AdminResponse(status: 200))
        .resetPassword(
          studentId: 's1',
          loginName: 'kid01',
          newPassword: 'newpass1',
        );
    expect(r.ok, isTrue);
    final bad = await svc(
      'p1',
      reset: const AdminResponse(status: 200),
    ).resetPassword(studentId: 's1', loginName: 'kid01', newPassword: 'kid01');
    expect(bad.error, StudentAdminError.badRequest);
  });

  test('学生登录：只认 STUDENT；开关关闭不发请求', () async {
    var n = 0;
    LoginTransport t(LoginResponse r) => (a, b) async {
      n++;
      return r;
    };
    final ok = StudentLoginController(
      t(const LoginResponse(status: 200, userId: 's1', kind: 'STUDENT')),
    );
    expect((await ok.login('Kid01', 'abc123')).ok, isTrue);
    expect(ok.userId, 's1');
    ok.logout();
    expect(ok.userId, isNull);

    final wrongKind = StudentLoginController(
      t(const LoginResponse(status: 200, userId: 'p1', kind: 'PARENT')),
    );
    expect(
      (await wrongKind.login('kid01', 'abc123')).error,
      LoginError.invalidCredentials,
    );
    expect(wrongKind.userId, isNull);

    final before = n;
    final off = StudentLoginController(
      t(const LoginResponse(status: 200, userId: 's1', kind: 'STUDENT')),
      enabled: false,
    );
    expect((await off.login('kid01', 'abc123')).ok, isFalse);
    expect(n, before);

    final locked = StudentLoginController(
      t(const LoginResponse(status: 423, error: 'locked')),
    );
    expect((await locked.login('kid01', 'abc123')).error, LoginError.locked);
  });
}
