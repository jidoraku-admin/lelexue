import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/identity_service_config.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';

const _body = '{"dailyLimitMinutes":40,"reminderLeadMinutes":5}';

void main() {
  test('地址未配置或非法时返回 null', () {
    expect(createPlaytimeConfigSource(baseUrl: ''), isNull);
    expect(createPlaytimeConfigSource(baseUrl: 'ftp://x'), isNull);
  });

  test('按身份服务地址抓取并解析下发配置', () async {
    Uri? seen;
    final client = MockClient((req) async {
      seen = req.url;
      return http.Response(_body, 200);
    });
    final s = createPlaytimeConfigSource(
      baseUrl: 'https://id.example.com',
      client: client,
      store: InMemoryPlaytimeStore(),
      sessionToken: () => 'tok',
    )!;
    final c = await s.load(UserId('u1'));
    expect(seen!.path, '/api/identity/accounts/u1/playtime-config');
    expect(c!.dailyLimitMinutes, 40);
    expect(c.reminderLeadMinutes, 5);
  });

  test('失败时回退缓存，404 返回 null', () async {
    var status = 200;
    final client = MockClient(
      (req) async => http.Response(status == 200 ? _body : '', status),
    );
    final s = createPlaytimeConfigSource(
      baseUrl: 'https://id.example.com',
      client: client,
      store: InMemoryPlaytimeStore(),
      sessionToken: () => 'tok',
    )!;
    await s.load(UserId('u1'));
    status = 500;
    expect((await s.load(UserId('u1')))!.dailyLimitMinutes, 40);
    status = 404;
    expect(await s.load(UserId('u1')), isNull);
  });
}
