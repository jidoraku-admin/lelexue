// MA-193：进度推送遇 401 用 hub 注入的 renewToken 换新令牌，只重发一次。
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_math/sync/server_sync.dart';

const _base = 'https://dp.example.com';

void main() {
  test('两个标签页：A 的令牌被 B 换发，推送 401 后用新令牌重发成功，进度不丢', () async {
    // 服务端只认 tok-new；A 内存里仍是 tok-old。
    var stored = 'tok-old';
    final seen = <String>[];
    final c = DataPlatformClient(
      baseUrl: _base,
      sessionToken: () => stored,
      renewToken: (failed) async {
        stored = 'tok-new'; // 重读存储，拿到 B 换发的新令牌
        return stored;
      },
      client: MockClient((req) async {
        final t = req.headers['Authorization']!;
        seen.add(t);
        return http.Response('{}', t == 'Bearer tok-new' ? 200 : 401);
      }),
    );
    final up = ProgressUploader(userId: 'stu-1', client: c);
    expect(await up.submit({'version': 1, 'xp': 50}), isTrue);
    expect(seen, ['Bearer tok-old', 'Bearer tok-new']);
    expect(up.hasPending, isFalse);
  });

  test('真正失效的令牌：只重发一次，不死循环，进度保留待同步', () async {
    var calls = 0;
    var renews = 0;
    final c = DataPlatformClient(
      baseUrl: _base,
      sessionToken: () => 'tok-bad',
      renewToken: (failed) async {
        renews++;
        return 'tok-bad2';
      },
      client: MockClient((req) async {
        calls++;
        return http.Response('{}', 401);
      }),
    );
    final up = ProgressUploader(userId: 'stu-1', client: c);
    expect(await up.submit({'xp': 1}), isFalse);
    expect(calls, 2);
    expect(renews, 1);
    expect(up.hasPending, isTrue);
    expect(c.canSend, isTrue); // 令牌仍是 tok-bad，但已记为被拒
  });

  test('renewToken 返回同一令牌或 null：不重发', () async {
    for (final fresh in <String?>['tok', null]) {
      var calls = 0;
      final c = DataPlatformClient(
        baseUrl: _base,
        sessionToken: () => 'tok',
        renewToken: (_) async => fresh,
        client: MockClient((req) async {
          calls++;
          return http.Response('{}', 401);
        }),
      );
      await expectLater(c.post('/x', {}), throwsStateError);
      expect(calls, 1);
    }
  });
}
