import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/session_store.dart';

/// S-81-g2：会话失效时查「账号是否已删」遇 404 不再卡死。
HttpAuthClient _client(int deletedStatus, [String body = '{}']) => HttpAuthClient(
      baseUrl: 'http://x',
      client: MockClient((r) async {
        if (r.url.path.endsWith('/sessions/refresh')) return http.Response('{}', 401);
        return http.Response(body, deletedStatus);
      }),
    );

void main() {
  const saved = StoredSession(sessionToken: 'x', userId: 'u1');

  test('404：按账号没被删处理，清令牌、不清本机数据', () async {
    final store = MemorySessionStore()..value = saved;
    final erased = <String>[];
    final a = AuthController(_client(404), store: store, eraseLocalData: (u) async => erased.add(u.value));
    await a.restore();
    expect(erased, isEmpty);
    expect(a.notice, isNull);
    expect(await store.load(), isNull);
  });

  test('deleted=true：清本机数据并提示', () async {
    final store = MemorySessionStore()..value = saved;
    final erased = <String>[];
    final a = AuthController(_client(200, '{"deleted":true}'),
        store: store, eraseLocalData: (u) async => erased.add(u.value));
    await a.restore();
    expect(erased, ['u1']);
    expect(a.notice, accountDeletedNotice);
    expect(await store.load(), isNull);
  });

  test('5xx：保留会话，下次再查', () async {
    final store = MemorySessionStore()..value = saved;
    final erased = <String>[];
    final a = AuthController(_client(503), store: store, eraseLocalData: (u) async => erased.add(u.value));
    await a.restore();
    expect(erased, isEmpty);
    expect((await store.load())!.userId, 'u1');
  });

  test('网络错误：保留会话', () async {
    final store = MemorySessionStore()..value = saved;
    final c = HttpAuthClient(
      baseUrl: 'http://x',
      client: MockClient((r) async {
        if (r.url.path.endsWith('/sessions/refresh')) return http.Response('{}', 401);
        throw http.ClientException('down');
      }),
    );
    final a = AuthController(c, store: store, eraseLocalData: (u) async {});
    await a.restore();
    expect((await store.load())!.userId, 'u1');
  });

  test('失效令牌→回登录页→未上传进度仍在', () async {
    final store = MemorySessionStore()..value = saved;
    final progress = <String>{'u1:pending'};
    final a = AuthController(_client(404),
        store: store, eraseLocalData: (u) async => progress.removeWhere((e) => e.startsWith(u.value)));
    await a.restore();
    expect(a.session, isNull);
    expect(await store.load(), isNull);
    expect(progress, {'u1:pending'});
  });
}
