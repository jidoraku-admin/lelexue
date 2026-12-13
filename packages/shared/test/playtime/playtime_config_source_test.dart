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

  group('HTTP 抓取实现', () {
    test('请求身份服务下发路径；200 解析并缓存，204 无配置', () async {
      final urls = <Uri>[];
      var status = 200;
      final s = remotePlaytimeConfigSource(
        identityBaseUrl: Uri.parse('http://identity.internal:8081/'),
        get: (url) async {
          urls.add(url);
          return (status: status, body: status == 200 ? good : '');
        },
        store: InMemoryPlaytimeStore(),
      );
      expect((await s.load(u))!.dailyLimitMinutes, 10);
      expect(
        urls.single.toString(),
        'http://identity.internal:8081/api/identity/accounts/u1/playtime-config',
      );
      // 204 且有缓存：回退缓存；无缓存用户：null
      status = 204;
      expect((await s.load(u))!.dailyLimitMinutes, 10);
      expect(await s.load(UserId('u2')), isNull);
    });

    test('非 200/204 与网络异常回退缓存或返回 null', () async {
      var mode = 'ok';
      final s = remotePlaytimeConfigSource(
        identityBaseUrl: Uri.parse('http://h/svc'),
        get: (url) async {
          if (mode == 'net') throw Exception('offline');
          return mode == 'ok'
              ? (status: 200, body: good)
              : (status: 500, body: 'err');
        },
        store: InMemoryPlaytimeStore(),
      );
      expect(await s.load(UserId('x')), isNotNull);
      mode = '500';
      expect((await s.load(UserId('x')))!.reminderLeadMinutes, 2);
      mode = 'net';
      expect((await s.load(UserId('x')))!.reminderLeadMinutes, 2);
      expect(await s.load(UserId('y')), isNull);
    });

    test('用户 ID 与路径前缀正确编码', () async {
      Uri? seen;
      final f = httpPlaytimeConfigFetcher(Uri.parse('http://h/svc'), (
        url,
      ) async {
        seen = url;
        return (status: 204, body: '');
      });
      expect(await f(UserId('a b/c')), isNull);
      expect(
        seen!.path,
        '/svc/api/identity/accounts/a%20b%2Fc/playtime-config',
      );
    });
  });
}
