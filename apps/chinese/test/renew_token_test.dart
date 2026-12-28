// CH-210：进度推送与掌握事件遇 401 用 hub 注入的 renewToken 换新令牌，只重发一次。
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chinese/data/mastery_sender.dart';
import 'package:lelexue_chinese/data/progress_sync.dart';

const _base = 'https://dp.example.com/';

void main() {
  test('两个标签页：A 的令牌被 B 换发，进度推送 401 后用新令牌重发成功，进度不丢', () async {
    var stored = 'tok-old';
    final seen = <String>[];
    final s = ChineseProgressSync(
      userId: 'u1',
      sessionToken: () => stored,
      renewToken: (failed) async => stored = 'tok-new',
      baseUrl: _base,
      client: MockClient((r) async {
        final t = r.headers['Authorization']!;
        seen.add(t);
        return http.Response('{}', t == 'Bearer tok-new' ? 200 : 401);
      }),
    );
    await s.sync(2, {'match'});
    expect(seen, ['Bearer tok-old', 'Bearer tok-new']);
    expect(s.pendingCount, 0);
  });

  test('真正失效的令牌：只重发一次，不死循环，进度保留待同步', () async {
    var calls = 0, renews = 0;
    final s = ChineseProgressSync(
      userId: 'u1',
      sessionToken: () => 'tok-bad',
      renewToken: (_) async {
        renews++;
        return 'tok-bad2';
      },
      baseUrl: _base,
      client: MockClient((r) async {
        calls++;
        return http.Response('{}', 401);
      }),
    );
    await s.sync(2, {'match'});
    await s.flush(); // 已被拒绝，令牌未变不再请求
    expect(calls, 2);
    expect(renews, 1);
    expect(s.pendingCount, 1);
  });

  test('掌握事件：401 后换令牌重发成功；仍 401 抛错', () async {
    var stored = 'tok-old';
    final ok = createMasterySender(
      baseUrl: _base,
      sessionToken: () => stored,
      renewToken: (_) async => stored = 'tok-new',
      client: MockClient(
        (r) async => http.Response(
          '{}',
          r.headers['Authorization'] == 'Bearer tok-new' ? 200 : 401,
        ),
      ),
    )!;
    await ok({'a': 1});
    var calls = 0;
    final bad = createMasterySender(
      baseUrl: _base,
      sessionToken: () => 't',
      renewToken: (_) async => 't2',
      client: MockClient((r) async {
        calls++;
        return http.Response('{}', 401);
      }),
    )!;
    await expectLater(bad({'a': 1}), throwsStateError);
    expect(calls, 2);
  });
}
