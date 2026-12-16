import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/identity_service_config.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';

void main() {
  test('时长配置来源：未配置地址为 null；配置后走下发接口并解析', () async {
    expect(createPlaytimeConfigSource(baseUrl: ''), isNull);
    Uri? seen;
    final src = createPlaytimeConfigSource(
      baseUrl: 'https://id.example.com',
      store: InMemoryPlaytimeStore(),
      sessionToken: () => 'tok',
      client: MockClient((req) async {
        seen = req.url;
        return http.Response(
          '{"dailyLimitMinutes":40,"reminderLeadMinutes":5}',
          200,
        );
      }),
    )!;
    final c = await src.load(UserId('stu-1'));
    expect(
      seen.toString(),
      'https://id.example.com/api/identity/accounts/stu-1/playtime-config',
    );
    expect(c!.dailyLimitMinutes, 40);
    expect(c.reminderLeadMinutes, 5);
  });

  test('时长配置来源：404 为 null', () async {
    final src = createPlaytimeConfigSource(
      baseUrl: 'https://id.example.com',
      store: InMemoryPlaytimeStore(),
      sessionToken: () => 'tok',
      client: MockClient((_) async => http.Response('', 404)),
    )!;
    expect(await src.load(UserId('stu-1')), isNull);
  });

  test('地址解析：空、无主机、非 http 协议均为 null', () {
    expect(parseIdentityBaseUrl(''), isNull);
    expect(parseIdentityBaseUrl('  '), isNull);
    expect(parseIdentityBaseUrl('example.com'), isNull);
    expect(parseIdentityBaseUrl('ftp://example.com'), isNull);
    expect(
      parseIdentityBaseUrl('https://id.example.com/')?.host,
      'id.example.com',
    );
  });

  test('未配置时不创建控制器', () {
    expect(createParentLoginController(baseUrl: ''), isNull);
  });

  test('已配置时登录走 /api/identity/login', () async {
    Uri? seen;
    final client = MockClient((req) async {
      seen = req.url;
      return http.Response(
        jsonEncode({'userId': 'u1', 'kind': 'PARENT'}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final c = createParentLoginController(
      baseUrl: 'https://id.example.com',
      client: client,
    )!;
    await c.login('parent01', 'password123');
    expect(c.userId, 'u1');
    expect(seen.toString(), 'https://id.example.com/api/identity/login');
  });

  test('工厂控制器的刷新与登出走配置的服务地址', () async {
    final paths = <String>[];
    final client = MockClient((req) async {
      paths.add(req.url.toString());
      final tok = req.url.path.endsWith('/login') ? 'tok1' : 'tok2';
      return http.Response(
        jsonEncode({'userId': 'u1', 'kind': 'PARENT', 'sessionToken': tok}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final c = createParentLoginController(
      baseUrl: 'https://id.example.com',
      client: client,
    )!;
    await c.login('parent01', 'password123');
    expect(await c.refresh(), isTrue);
    expect(c.sessionToken, 'tok2');
    c.logout();
    await Future<void>.delayed(Duration.zero);
    expect(paths, [
      'https://id.example.com/api/identity/login',
      'https://id.example.com/api/identity/sessions/refresh',
      'https://id.example.com/api/identity/sessions/logout',
    ]);
  });
}
