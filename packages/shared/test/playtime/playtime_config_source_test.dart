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

  // 身份服务抓取实现（S-46-b）。
  test('抓取实现：拼接接口地址并在 200 时返回正文', () async {
    Uri? seen;
    final f = identityPlaytimeConfigFetcher(Uri.parse('https://gw.test/base/'),
        (url) async {
      seen = url;
      return const PlaytimeHttpResponse(200, good);
    });
    expect(await f(UserId('stu 1')), good);
    expect(seen.toString(),
        'https://gw.test/base/api/identity/accounts/stu%201/playtime-config');
  });

  test('抓取实现：204 返回 null；其他状态码抛错并由缓存来源回退', () async {
    final f204 = identityPlaytimeConfigFetcher(Uri.parse('https://gw.test'),
        (_) async => const PlaytimeHttpResponse(204, ''));
    expect(await f204(u), isNull);

    final f500 = identityPlaytimeConfigFetcher(Uri.parse('https://gw.test'),
        (_) async => const PlaytimeHttpResponse(500, ''));
    expect(() => f500(u), throwsStateError);

    final store = InMemoryPlaytimeStore();
    await CachedPlaytimeConfigSource((_) async => good, store).load(u);
    final src = CachedPlaytimeConfigSource(f500, store);
    expect((await src.load(u))!.dailyLimitMinutes, 10);
  });
}
