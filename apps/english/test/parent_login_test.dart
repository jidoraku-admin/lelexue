import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/parent_login.dart';

void main() {
  test('家长账号规则：6–20 位小写字母数字且含字母', () {
    expect(isParentLoginName('parent01'), isTrue);
    expect(isParentLoginName('  Parent01 '), isTrue);
    expect(isParentLoginName('12345678'), isFalse);
    expect(isParentLoginName('abc12'), isFalse);
    expect(isParentLoginName('a' * 21), isFalse);
    expect(isParentLoginName('par_ent1'), isFalse);
  });

  test('口令规则：8–32 位且不等于账号', () {
    expect(isParentPassword('pass1234', 'parent01'), isTrue);
    expect(isParentPassword('short7x', 'parent01'), isFalse);
    expect(isParentPassword('p' * 33, 'parent01'), isFalse);
    expect(isParentPassword('parent01', 'Parent01'), isFalse);
  });

  test('成功登录后 userId 可被英语读取，登出清空', () async {
    String? seenName;
    final c = ParentLoginController((n, p) async {
      seenName = n;
      return const LoginResponse(status: 200, userId: 'u1', kind: 'PARENT');
    });
    expect(c.userId, isNull);
    final o = await c.login('Parent01', 'pass1234');
    expect(o.ok, isTrue);
    expect(seenName, 'parent01');
    expect(c.userId, 'u1');
    c.logout();
    expect(c.signedIn, isFalse);
  });

  test('错误码映射', () async {
    Future<LoginError?> run(LoginResponse r) async {
      final c = ParentLoginController((n, p) async => r);
      return (await c.login('parent01', 'pass1234')).error;
    }

    expect(
      await run(const LoginResponse(status: 401, error: 'invalid_credentials')),
      LoginError.invalidCredentials,
    );
    expect(
      await run(const LoginResponse(status: 423, error: 'locked')),
      LoginError.locked,
    );
    expect(
      await run(const LoginResponse(status: 400, error: 'bad_request')),
      LoginError.badRequest,
    );
  });

  test('学生账号走家长入口按凭证无效处理，且不登录', () async {
    final c = ParentLoginController(
      (n, p) async =>
          const LoginResponse(status: 200, userId: 's1', kind: 'STUDENT'),
    );
    final o = await c.login('parent01', 'pass1234');
    expect(o.error, LoginError.invalidCredentials);
    expect(c.userId, isNull);
  });

  test('本地格式非法不发请求；网络异常返回 network', () async {
    var calls = 0;
    final c = ParentLoginController((n, p) async {
      calls++;
      throw Exception('down');
    });
    expect(
      (await c.login('ab', 'pass1234')).error,
      LoginError.invalidCredentials,
    );
    expect(calls, 0);
    expect((await c.login('parent01', 'pass1234')).error, LoginError.network);
    expect(calls, 1);
  });

  test('服务端要求改口令：登录与刷新带出标记，登出后清除', () async {
    final c = ParentLoginController(
      (n, p) async => const LoginResponse(
        status: 200,
        userId: 'u1',
        kind: 'PARENT',
        sessionToken: 't1',
        mustChangePassword: true,
      ),
      refreshTransport: (t) async => const LoginResponse(
        status: 200,
        userId: 'u1',
        kind: 'PARENT',
        sessionToken: 't2',
        mustChangePassword: false,
      ),
    );
    final o = await c.login('parent01', 'pass1234');
    expect(o.success!.mustChangePassword, isTrue);
    expect(c.mustChangePassword, isTrue);
    expect(await c.refresh(), isTrue);
    expect(c.mustChangePassword, isFalse);
    c.logout();
    expect(c.mustChangePassword, isFalse);
  });
}
