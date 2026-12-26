import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/session_store.dart';

/// S-74-b：账号数据被删除后，下次启动清除本机数据并提示。
class _C implements AuthClient, DeletionChecker {
  bool deleted = false;
  bool checkFails = false;
  int checks = 0;

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async =>
      throw const AuthException('invalid_credentials');

  @override
  Future<AuthSession> refresh(String t) async => throw const AuthException('invalid_session');

  @override
  Future<void> logout(String t) async {}

  @override
  Future<bool> isDeleted(String userId) async {
    checks++;
    if (checkFails) throw const AuthException('network');
    return deleted;
  }
}

void main() {
  const saved = StoredSession(sessionToken: 'x', userId: 'u1');

  test('账号已删除：清除该用户本机数据、清令牌并留提示', () async {
    final store = MemorySessionStore()..value = saved;
    final erased = <String>[];
    final a = AuthController(_C()..deleted = true, store: store, eraseLocalData: (u) async => erased.add(u.value));
    await a.restore();
    expect(erased, ['u1']);
    expect(a.notice, accountDeletedNotice);
    expect(await store.load(), isNull);
    a.clearNotice();
    expect(a.notice, isNull);
  });

  test('会话失效但账号还在：不清本机数据', () async {
    final store = MemorySessionStore()..value = saved;
    final erased = <String>[];
    final a = AuthController(_C(), store: store, eraseLocalData: (u) async => erased.add(u.value));
    await a.restore();
    expect(erased, isEmpty);
    expect(a.notice, isNull);
    expect(await store.load(), isNull);
  });

  test('查询失败：保留令牌与用户编号，下次启动再查', () async {
    final store = MemorySessionStore()..value = saved;
    final erased = <String>[];
    final c = _C()..checkFails = true;
    final a = AuthController(c, store: store, eraseLocalData: (u) async => erased.add(u.value));
    await a.restore();
    expect(erased, isEmpty);
    expect((await store.load())!.userId, 'u1');
    c
      ..checkFails = false
      ..deleted = true;
    final b = AuthController(c, store: store, eraseLocalData: (u) async => erased.add(u.value));
    await b.restore();
    expect(erased, ['u1']);
    expect(b.notice, isNotNull);
  });

  test('旧版保存的会话没有用户编号：不查询、只清令牌', () async {
    final store = MemorySessionStore()..value = const StoredSession(sessionToken: 'x');
    final c = _C()..deleted = true;
    final a = AuthController(c, store: store, eraseLocalData: (u) async {});
    await a.restore();
    expect(c.checks, 0);
    expect(await store.load(), isNull);
  });
}
