// S-46-b：时长配置下发的客户端抓取实现测试（数值均为测试用，非线上配置）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';
import 'package:shared/playtime/playtime_config_http.dart';
import 'package:shared/playtime/playtime_config_source.dart';

void main() {
  final u = UserId('u1');
  const good = '{"dailyLimitMinutes": 10, "reminderLeadMinutes": 2}';

  HttpPlaytimeConfigFetcher fetcher(
    Future<PlaytimeHttpResponse> Function(Uri, Map<String, String>) get, {
    String base = 'https://id.example',
  }) =>
      HttpPlaytimeConfigFetcher(
        baseUrl: Uri.parse(base),
        get: get,
        headers: const {'X-Test': 'k'},
      );

  test('请求地址与请求头正确，200 返回原始 JSON', () async {
    Uri? seenUrl;
    Map<String, String>? seenHeaders;
    final f = fetcher((url, h) async {
      seenUrl = url;
      seenHeaders = h;
      return const PlaytimeHttpResponse(200, good);
    });
    expect(await f.fetch(u), good);
    expect(seenUrl.toString(),
        'https://id.example/api/identity/accounts/u1/playtime-config');
    expect(seenHeaders, {'X-Test': 'k'});
  });

  test('baseUrl 带路径前缀时拼接正确', () async {
    Uri? seen;
    final f = fetcher((url, h) async {
      seen = url;
      return const PlaytimeHttpResponse(204, '');
    }, base: 'https://gw.example/svc/');
    await f.fetch(u);
    expect(seen!.path, '/svc/api/identity/accounts/u1/playtime-config');
  });

  test('204 返回 null；其他状态码抛异常', () async {
    expect(
        await fetcher((_, __) async => const PlaytimeHttpResponse(204, ''))
            .fetch(u),
        isNull);
    expect(
      fetcher((_, __) async => const PlaytimeHttpResponse(404, '')).fetch(u),
      throwsA(isA<PlaytimeConfigFetchException>()),
    );
    expect(
      fetcher((_, __) async => const PlaytimeHttpResponse(500, '')).fetch(u),
      throwsA(isA<PlaytimeConfigFetchException>()),
    );
  });

  test('接入缓存来源：成功下发后，断网回退到上次配置', () async {
    var online = true;
    final src = CachedPlaytimeConfigSource(
      fetcher((_, __) async {
        if (!online) throw Exception('offline');
        return const PlaytimeHttpResponse(200, good);
      }).fetch,
      InMemoryPlaytimeStore(),
    );
    expect((await src.load(u))!.dailyLimitMinutes, 10);
    online = false;
    expect((await src.load(u))!.dailyLimitMinutes, 10);
  });

  test('从未下发过（204）且无缓存时返回 null，不假设数值', () async {
    final src = CachedPlaytimeConfigSource(
      fetcher((_, __) async => const PlaytimeHttpResponse(204, '')).fetch,
      InMemoryPlaytimeStore(),
    );
    expect(await src.load(u), isNull);
  });
}
