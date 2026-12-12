import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/http_login_transport.dart';
import 'package:lelexue_english/domain/parent_login.dart';

void main() {
  final base = Uri.parse('https://api.example.test/');

  Future<LoginOutcome> run(MockClient m) =>
      ParentLoginController(httpLoginTransport(baseUrl: base, client: m))
          .login('parent01', 'password1');

  test(
    'POST /api/identity/login，请求体含 type=parent、loginName 与 password',
    () async {
      late http.Request seen;
      final t = httpLoginTransport(
        baseUrl: base,
        client: MockClient((r) async {
          seen = r;
          return http.Response('{"userId":"u1","kind":"PARENT"}', 200);
        }),
      );
      final r = await t('parent01', 'password1');
      expect(seen.method, 'POST');
      expect(
        seen.url.toString(),
        'https://api.example.test/api/identity/login',
      );
      expect(jsonDecode(seen.body), {
        'type': 'parent',
        'loginName': 'parent01',
        'password': 'password1',
      });
      expect(r.status, 200);
      expect(r.userId, 'u1');
      expect(r.kind, 'PARENT');
    },
  );

  test('会话令牌：解析 sessionToken/expiresAt，退出后清除', () async {
    final c = ParentLoginController(
      httpLoginTransport(
        baseUrl: base,
        client: MockClient(
          (_) async => http.Response(
            '{"userId":"u1","kind":"PARENT","sessionToken":"tok",'
            '"expiresAt":"2026-12-12T00:00:00Z"}',
            200,
          ),
        ),
      ),
    );
    final o = await c.login('parent01', 'password1');
    expect(o.success!.sessionToken, 'tok');
    expect(o.success!.expiresAt, '2026-12-12T00:00:00Z');
    expect(c.sessionToken, 'tok');
    c.logout();
    expect(c.sessionToken, isNull);
  });

  test('与控制器联调：成功、locked、非 JSON 响应、网络异常', () async {
    final ok = await run(
      MockClient(
        (_) async => http.Response('{"userId":"u1","kind":"PARENT"}', 200),
      ),
    );
    expect(ok.ok, isTrue);

    final locked = await run(
      MockClient((_) async => http.Response('{"error":"locked"}', 423)),
    );
    expect(locked.error, LoginError.locked);

    final bad = await run(
      MockClient((_) async => http.Response('<html>', 502)),
    );
    expect(bad.error, LoginError.invalidCredentials);

    final net = await run(
      MockClient((_) async => throw http.ClientException('x')),
    );
    expect(net.error, LoginError.network);
  });

  test('超时抛出，控制器映射为 network', () async {
    final out = await ParentLoginController(
      httpLoginTransport(
        baseUrl: base,
        timeout: const Duration(milliseconds: 20),
        client: MockClient(
          (_) => Future.delayed(
            const Duration(milliseconds: 200),
            () => http.Response('{}', 200),
          ),
        ),
      ),
    ).login('parent01', 'password1');
    expect(out.error, LoginError.network);
  });

  test('logout 清本地并 POST /sessions/logout 带令牌；网络失败不抛', () async {
    final seen = <http.Request>[];
    var fail = false;
    final m = MockClient((r) async {
      if (r.url.path.endsWith('/login')) {
        return http.Response(
          '{"userId":"u1","kind":"PARENT","sessionToken":"tok"}',
          200,
        );
      }
      seen.add(r);
      if (fail) throw Exception('offline');
      return http.Response('{"status":"ok"}', 200);
    });
    final c = ParentLoginController(
      httpLoginTransport(baseUrl: base, client: m),
      logoutTransport: httpLogoutTransport(baseUrl: base, client: m),
    );
    await c.login('parent01', 'password1');
    c.logout();
    await Future<void>.delayed(Duration.zero);
    expect(c.signedIn, isFalse);
    expect(seen.single.url.path, '/api/identity/sessions/logout');
    expect(jsonDecode(seen.single.body), {'sessionToken': 'tok'});

    fail = true;
    await c.login('parent01', 'password1');
    c.logout();
    await Future<void>.delayed(Duration.zero);
    expect(c.sessionToken, isNull);
    c.logout(); // 未登录再登出：不发请求
    expect(seen.length, 2);
  });

  test('refresh 轮换令牌；401 清会话；网络失败保留会话', () async {
    var mode = 'ok';
    final bodies = <String>[];
    final m = MockClient((r) async {
      if (r.url.path.endsWith('/login')) {
        return http.Response(
          '{"userId":"u1","kind":"PARENT","sessionToken":"tok1"}',
          200,
        );
      }
      bodies.add(r.body);
      if (mode == 'offline') throw Exception('offline');
      if (mode == '401') {
        return http.Response('{"error":"invalid_session"}', 401);
      }
      return http.Response(
        '{"userId":"u1","kind":"PARENT","sessionToken":"tok2","expiresAt":"x"}',
        200,
      );
    });
    final c = ParentLoginController(
      httpLoginTransport(baseUrl: base, client: m),
      refreshTransport: httpRefreshTransport(baseUrl: base, client: m),
    );
    expect(await c.refresh(), isFalse); // 未登录
    await c.login('parent01', 'password1');
    expect(await c.refresh(), isTrue);
    expect(c.sessionToken, 'tok2');
    expect(jsonDecode(bodies.single), {'sessionToken': 'tok1'});
    mode = 'offline';
    expect(await c.refresh(), isFalse);
    expect(c.signedIn, isTrue);
    mode = '401';
    expect(await c.refresh(), isFalse);
    expect(c.signedIn, isFalse);
    expect(c.sessionToken, isNull);
  });

  test('解析 mustChangePassword', () async {
    final c = ParentLoginController(
      httpLoginTransport(
        baseUrl: base,
        client: MockClient(
          (_) async => http.Response(
            '{"userId":"u1","kind":"PARENT","sessionToken":"tok",'
            '"mustChangePassword":true}',
            200,
          ),
        ),
      ),
    );
    final o = await c.login('parent01', 'password1');
    expect(o.success!.mustChangePassword, isTrue);
    expect(c.mustChangePassword, isTrue);
  });
}
