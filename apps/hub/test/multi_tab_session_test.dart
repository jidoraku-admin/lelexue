import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/session_store.dart';
import 'package:shared/core/user_id.dart';

/// 模拟身份服务：refresh 轮换（先撤销旧令牌再发新令牌）。
class _Server implements AuthClient {
  final valid = <String>{};
  int n = 0;
  AuthSession _s(String t) => AuthSession(
      userId: UserId('u1'),
      kind: AuthKind.student,
      sessionToken: t,
      expiresAt: '2999-01-01T00:00:00Z');
  @override
  Future<AuthSession> login(
      {required String type,
      required String loginName,
      required String password}) async {
    final t = 't${++n}';
    valid.add(t);
    return _s(t);
  }

  @override
  Future<AuthSession> refresh(String t) async {
    if (!valid.remove(t)) throw const AuthException('invalid_session');
    final nt = 't${++n}';
    valid.add(nt);
    return _s(nt);
  }

  @override
  Future<void> logout(String t) async => valid.remove(t);
}

class _StaleOnce implements SessionStore {
  _StaleOnce(this._inner, this._stale);
  final SessionStore _inner;
  final StoredSession _stale;
  bool _first = true;
  @override
  Future<StoredSession?> load() async {
    if (_first) {
      _first = false;
      return _stale;
    }
    return _inner.load();
  }

  @override
  Future<void> save(StoredSession s) => _inner.save(s);
  @override
  Future<void> clear() => _inner.clear();
}

void main() {
  late _Server server;
  late MemorySessionStore store; // 两个标签页共用一份存储
  late AuthController a;
  setUp(() async {
    server = _Server();
    store = MemorySessionStore();
    a = AuthController(server, store: store);
    await a.login(type: 'student', loginName: 'x', password: 'y');
  });

  test('B restore 换发后，A 401 用 renewToken 取到新令牌且可用', () async {
    final old = a.session!.sessionToken;
    final b = AuthController(server, store: store);
    await b.restore();
    expect(server.valid.contains(old), isFalse);
    final fresh = await a.renewToken(old);
    expect(fresh, b.session!.sessionToken);
    expect(server.valid.contains(fresh), isTrue);
    expect(a.session!.sessionToken, fresh);
  });

  test('两页同时 restore 都不被清登录', () async {
    final b = AuthController(server, store: store);
    final c = AuthController(server, store: store);
    await Future.wait([b.restore(), c.restore()]);
    expect(b.isLoggedIn, isTrue);
    expect(c.isLoggedIn, isTrue);
    expect(await store.load(), isNotNull);
  });

  test('读到旧令牌时存储已被换新：用新令牌重试一次成功', () async {
    final stale = StoredSession(
        sessionToken: a.session!.sessionToken,
        expiresAt: '2999-01-01T00:00:00Z',
        userId: 'u1');
    final b = AuthController(server, store: store);
    await b.restore();
    final a2 = AuthController(server, store: _StaleOnce(store, stale));
    await a2.restore();
    expect(a2.isLoggedIn, isTrue);
  });

  test('真正失效的令牌：renewToken 返回 null，restore 清登录，不死循环', () async {
    final tok = a.session!.sessionToken;
    server.valid.clear();
    expect(await a.renewToken(tok), isNull);
    final b = AuthController(server, store: store);
    await b.restore();
    expect(b.isLoggedIn, isFalse);
    expect(await store.load(), isNull);
  });

  test('syncFromStore：标签页重新可见时采用别的标签页换发的新令牌', () async {
    final old = a.session!.sessionToken;
    final b = AuthController(server, store: store);
    await b.restore();
    await a.syncFromStore();
    expect(a.session!.sessionToken, b.session!.sessionToken);
    expect(a.session!.sessionToken, isNot(old));
  });
}
