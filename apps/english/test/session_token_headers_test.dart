import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/data/mastery_sender.dart';
import 'package:lelexue_english/domain/http_minor_state_transport.dart';
import 'package:lelexue_english/domain/identity_service_config.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';

/// EN-T-240：会话令牌请求头（hub-contract 第 9 节）。
void main() {
  test('掌握事件带 Authorization: Bearer，无令牌不发请求', () async {
    String? token = 'tok';
    final seen = <Map<String, String>>[];
    final send = createMasterySender(
      baseUrl: 'https://x.test',
      sessionToken: () => token,
      client: MockClient((r) async {
        seen.add(r.headers);
        return http.Response('', 200);
      }),
    )!;
    await send({'userId': 'u1'});
    expect(seen.single['Authorization'], 'Bearer tok');
    expect(seen.single.containsKey('X-Lelexue-Session-Token'), isFalse);
    token = null;
    await expectLater(send({'userId': 'u1'}), throwsStateError);
    expect(seen.length, 1);
  });

  test('minor-state 带 X-Lelexue-Session-Token，不带 Authorization', () async {
    String? token = 'tok';
    final seen = <Map<String, String>>[];
    final t = httpMinorStateTransport(
      baseUrl: Uri.parse('https://x.test'),
      sessionToken: () => token,
      client: MockClient((r) async {
        seen.add(r.headers);
        return http.Response('{}', 200);
      }),
    );
    await t('u1');
    expect(seen.single['X-Lelexue-Session-Token'], 'tok');
    expect(seen.single.containsKey('Authorization'), isFalse);
    token = null;
    await expectLater(t('u1'), throwsStateError);
    expect(seen.length, 1);
  });

  test('playtime-config 带 X-Lelexue-Session-Token，无令牌不发请求', () async {
    var calls = 0;
    String? last;
    final none = createPlaytimeConfigSource(
      baseUrl: 'https://x.test',
      sessionToken: () => null,
      store: InMemoryPlaytimeStore(),
      client: MockClient((r) async {
        calls++;
        return http.Response('', 404);
      }),
    )!;
    await none.load(UserId('u1'));
    expect(calls, 0);
    final withToken = createPlaytimeConfigSource(
      baseUrl: 'https://x.test',
      sessionToken: () => 'tok',
      store: InMemoryPlaytimeStore(),
      client: MockClient((r) async {
        calls++;
        last = r.headers['X-Lelexue-Session-Token'];
        return http.Response('', 404);
      }),
    )!;
    await withToken.load(UserId('u1'));
    expect(calls, 1);
    expect(last, 'tok');
  });
}
