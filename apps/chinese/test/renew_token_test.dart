// CH-208：进度推送遇 401 用 hub 注入的 renewToken 换新令牌，只重发一次。
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chinese/data/mastery_sender.dart';
import 'package:lelexue_chinese/data/progress_sync.dart';

const _base = 'https://dp.example.com';

void main() {
  test('两个标签页：A 的令牌被 B 换发，进度推送 401 后用新令牌重发成功，进度不丢', () async {
    var stored = 'tok-old';
    final seen = <String>[];
    final s = ChineseProgressSync(
      userId: 'stu-1',
      baseUrl: _base,
      sessionToken: () => stored,
      renewToken: (failed) async => stored = 'tok-new',
      client: MockClient((req) async {
        final t = req.headers['Authorization']!;
        seen.add(t);
        return http.Response('ok', t == 'Bearer tok-new' ? 200 : 401);
      }),
    );
    await s.sync(1, {'a'});
    expect(seen, ['Bearer tok-old', 'Bearer tok-new']);
    expect(s.pendingCount, 0);
  });

  test('掌握事件上报同样 401 后重发成功', () async {
    final seen = <String>[];
    final send = createMasterySender(
      baseUrl: _base,
      sessionToken: () => 'tok-old',
      renewToken: (_) async => 'tok-new',
      client: MockClient((req) async {
        final t = req.headers['Authorization']!;
        seen.add(t);
        return http.Response('ok', t == 'Bearer tok-new' ? 200 : 401);
      }),
    )!;
    await send(<String, Object?>{'x': 1});
    expect(seen, ['Bearer tok-old', 'Bearer tok-new']);
  });

  test('真正失效的令牌：只重发一次，不死循环，进度保留，令牌不变不再重试', () async {
    var calls = 0;
    var renews = 0;
    final s = ChineseProgressSync(
      userId: 'stu-1',
      baseUrl: _base,
      sessionToken: () => 'tok-bad',
      renewToken: (_) async {
        renews++;
        return 'tok-bad2';
      },
      client: MockClient((req) async {
        calls++;
        return http.Response('no', 401);
      }),
    );
    await s.sync(1, {'a'});
    expect(calls, 2);
    expect(renews, 1);
    expect(s.pendingCount, 1);
    await s.flush();
    expect(calls, 2);
  });

  test('renewToken 返回同一令牌或 null：不重发', () async {
    for (final fresh in <String?>['tok', null]) {
      var calls = 0;
      final send = createMasterySender(
        baseUrl: _base,
        sessionToken: () => 'tok',
        renewToken: (_) async => fresh,
        client: MockClient((req) async {
          calls++;
          return http.Response('no', 401);
        }),
      )!;
      await expectLater(send(<String, Object?>{}), throwsStateError);
      expect(calls, 1);
    }
  });
}
