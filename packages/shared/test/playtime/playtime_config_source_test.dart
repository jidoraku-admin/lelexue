// S-46-b：时长配置下发解析与缓存回退测试（数值均为测试用，非线上配置）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';
import 'package:shared/playtime/playtime_config_source.dart';

void main() {
  final u = UserId('u1');
  const good = '{"dailyLimitMinutes": 10, "reminderLeadMinutes": 2}';

  test('解析合法配置', () {
    final c = parsePlaytimeConfig({
      'dailyLimitMinutes': 10,
      'reminderLeadMinutes': 2,
    });
    expect(c!.dailyLimitMinutes, 10);
    expect(c.reminderLeadMinutes, 2);
  });

  test('缺字段、类型错、数值越界返回 null', () {
    expect(parsePlaytimeConfig(null), isNull);
    expect(parsePlaytimeConfig({'dailyLimitMinutes': 10}), isNull);
    expect(
      parsePlaytimeConfig({
        'dailyLimitMinutes': '10',
        'reminderLeadMinutes': 2,
      }),
      isNull,
    );
    expect(
      parsePlaytimeConfig({'dailyLimitMinutes': 0, 'reminderLeadMinutes': 0}),
      isNull,
    );
    expect(
      parsePlaytimeConfig({'dailyLimitMinutes': 5, 'reminderLeadMinutes': 5}),
      isNull,
    );
  });

  test('下发成功后缓存；之后抓取失败回退缓存', () async {
    final store = InMemoryPlaytimeStore();
    var fail = false;
    final s = CachedPlaytimeConfigSource(
      (_) async => fail ? throw Exception('offline') : good,
      store,
    );
    expect((await s.load(u))!.dailyLimitMinutes, 10);
    fail = true;
    expect((await s.load(u))!.reminderLeadMinutes, 2);
  });

  test('从未取得配置时返回 null，无默认数值', () async {
    final s = CachedPlaytimeConfigSource(
      (_) async => throw Exception('x'),
      InMemoryPlaytimeStore(),
    );
    expect(await s.load(u), isNull);
  });

  test('下发非法内容时回退缓存，不覆盖缓存', () async {
    final store = InMemoryPlaytimeStore();
    var body = good;
    final s = CachedPlaytimeConfigSource((_) async => body, store);
    await s.load(u);
    body = '{"dailyLimitMinutes": 1, "reminderLeadMinutes": 9}';
    expect((await s.load(u))!.dailyLimitMinutes, 10);
    body = 'not json';
    expect((await s.load(u))!.dailyLimitMinutes, 10);
  });

  test('按用户隔离', () async {
    final s = CachedPlaytimeConfigSource(
      (id) async => id.value == 'u1' ? good : throw Exception('x'),
      InMemoryPlaytimeStore(),
    );
    await s.load(u);
    expect(await s.load(UserId('u2')), isNull);
  });

  group('identityPlaytimeConfigFetcher', () {
    final base = Uri.parse('http://identity.internal:8080/');

    test('请求路径、头与 200 响应体', () async {
      Uri? seen;
      Map<String, String>? seenHeaders;
      final f = identityPlaytimeConfigFetcher(
        baseUrl: base,
        headers: const {'X-Test': '1'},
        httpGet: (uri, headers) async {
          seen = uri;
          seenHeaders = headers;
          return (status: 200, body: good);
        },
      );
      expect(await f(UserId('a b')), good);
      expect(
        seen.toString(),
        'http://identity.internal:8080/api/identity/accounts/a%20b/playtime-config',
      );
      expect(seenHeaders, {'X-Test': '1'});
    });

    test('404 返回 null，其他状态抛异常', () async {
      var status = 404;
      final f = identityPlaytimeConfigFetcher(
        baseUrl: base,
        httpGet: (_, __) async => (status: status, body: ''),
      );
      expect(await f(u), isNull);
      status = 500;
      expect(() => f(u), throwsStateError);
    });

    test('404 清除旧缓存，5xx 仍回退缓存', () async {
      final store = InMemoryPlaytimeStore();
      var status = 200;
      final s = CachedPlaytimeConfigSource(
        identityPlaytimeConfigFetcher(
          baseUrl: base,
          httpGet: (_, __) async => (status: status, body: good),
        ),
        store,
      );
      expect((await s.load(u))!.dailyLimitMinutes, 10);
      status = 500;
      expect((await s.load(u))!.dailyLimitMinutes, 10);
      status = 404;
      expect(await s.load(u), isNull);
      status = 500;
      expect(await s.load(u), isNull);
    });
  });
}
