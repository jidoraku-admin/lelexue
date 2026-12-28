import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/data/mastery_sender.dart';
import 'package:lelexue_english/data/progress_pull.dart';
import 'package:lelexue_english/data/progress_sync_scope.dart';
import 'package:shared/progress/progress_pull.dart';

/// EN-T-714（S-81-k）：进度推送与取回遇 401，用 hub 注入的 renewToken 换令牌重发一次；
/// 仍 401 才当登录失效，不死循环。
void main() {
  // 两个标签页：A 手里的 'old' 已被 B 换发作废，服务端只认 'new'。
  MockClient server(List<String> seen) => MockClient((r) async {
    final auth = r.headers['Authorization'];
    seen.add(auth ?? '');
    return http.Response('[]', auth == 'Bearer new' ? 200 : 401);
  });

  test('进度上传：A 的令牌被 B 换发后 401，换新令牌重发成功，进度不丢', () async {
    final seen = <String>[];
    final failed = <String?>[];
    final up = createProgressUploader(
      userId: () => 'u1',
      baseUrl: 'https://dp.test',
      client: server(seen),
      sessionToken: () => 'old',
      renewToken: (f) async {
        failed.add(f);
        return 'new';
      },
    )!;
    await up('Unit 1', '{"xp":5}');
    expect(seen, ['Bearer old', 'Bearer new']);
    expect(failed, ['old']);
  });

  test('掌握事件：同样 401 后重发一次成功', () async {
    final seen = <String>[];
    final send = createMasterySender(
      baseUrl: 'https://dp.test',
      client: server(seen),
      sessionToken: () => 'old',
      renewToken: (f) async => 'new',
    )!;
    await send({'userId': 'u1'});
    expect(seen, ['Bearer old', 'Bearer new']);
  });

  test('真正失效的令牌：只重发一次就抛错，不死循环（进度保留待同步）', () async {
    final seen = <String>[];
    var renews = 0;
    final client = MockClient((r) async {
      seen.add(r.headers['Authorization'] ?? '');
      return http.Response('', 401);
    });
    final up = createProgressUploader(
      userId: () => 'u1',
      baseUrl: 'https://dp.test',
      client: client,
      sessionToken: () => 'dead',
      renewToken: (f) async {
        renews++;
        return 'dead2';
      },
    )!;
    await expectLater(up('Unit 1', '{}'), throwsStateError);
    expect(seen, ['Bearer dead', 'Bearer dead2']);
    expect(renews, 1);
  });

  test('换不到新令牌（null、空、与旧令牌相同）不重发', () async {
    for (final fresh in <String?>[null, '', 'old']) {
      final seen = <String>[];
      final send = createMasterySender(
        baseUrl: 'https://dp.test',
        client: server(seen),
        sessionToken: () => 'old',
        renewToken: (f) async => fresh,
      )!;
      await expectLater(send({}), throwsStateError);
      expect(seen, ['Bearer old'], reason: '换到 $fresh');
    }
  });

  test('没传 renewToken：行为不变，401 直接抛错', () async {
    final seen = <String>[];
    final send = createMasterySender(
      baseUrl: 'https://dp.test',
      client: server(seen),
      sessionToken: () => 'old',
    )!;
    await expectLater(send({}), throwsStateError);
    expect(seen.length, 1);
  });

  test('进度取回：401 后换令牌重发成功；真失效只重发一次', () async {
    final seen = <String>[];
    final ok = createProgressPullClient(
      baseUrl: 'https://dp.test',
      client: server(seen),
      sessionToken: () => 'old',
      renewToken: (f) async => 'new',
    );
    final r = await ok.pull();
    expect(r.status, ProgressPullStatus.ok);
    expect(seen, ['Bearer old', 'Bearer new']);

    final seen2 = <String>[];
    final dead = createProgressPullClient(
      baseUrl: 'https://dp.test',
      client: MockClient((q) async {
        seen2.add(q.headers['Authorization'] ?? '');
        return http.Response('', 401);
      }),
      sessionToken: () => 'dead',
      renewToken: (f) async => 'dead2',
    );
    expect((await dead.pull()).status, ProgressPullStatus.unauthorized);
    expect(seen2, ['Bearer dead', 'Bearer dead2']);
    // 已知被拒的令牌不再请求，不死循环。
    expect((await dead.pull()).status, ProgressPullStatus.unauthorized);
    expect(seen2.length, 2);
  });
}
