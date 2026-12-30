import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/user_scope.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/data/mastery_sender.dart';
import 'package:lelexue_english/data/progress_sync_scope.dart';
import 'package:lelexue_english/domain/http_minor_state_transport.dart';
import 'package:lelexue_english/domain/identity_service_config.dart';
import 'package:lelexue_english/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/playtime/local_playtime_tracker.dart';

/// EN-T-240：会话令牌与请求头（hub-contract.md 第 9 节）。
void main() {
  // 入口先让本地数据属于当前学生（读存储）；这里直接标成已就绪，测试不关心换学生。
  setUp(() => markEnglishUserScopedForTest('stu-001'));
  test('掌握事件带 Authorization: Bearer；无令牌不发请求；非 2xx 抛错', () async {
    final heads = <Map<String, String>>[];
    var status = 200;
    String? token = 'tok-1';
    final send = createMasterySender(
      baseUrl: 'https://dp.test',
      sessionToken: () => token,
      client: MockClient((r) async {
        heads.add(r.headers);
        return http.Response('', status);
      }),
    )!;
    await send({'userId': 'u1'});
    expect(heads.single['Authorization'], 'Bearer tok-1');
    expect(heads.single.containsKey('X-Lelexue-Session-Token'), isFalse);
    token = null;
    await expectLater(send({'userId': 'u1'}), throwsStateError);
    expect(heads.length, 1);
    token = 'tok-2';
    status = 500;
    await expectLater(send({'userId': 'u1'}), throwsStateError);
    expect(heads.last['Authorization'], 'Bearer tok-2');
  });

  test('未传 sessionToken 时掌握事件与进度都不发请求', () async {
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      return http.Response('', 200);
    });
    final m = createMasterySender(baseUrl: 'https://dp.test', client: client)!;
    final p = createProgressUploader(
      userId: () => 'u1',
      baseUrl: 'https://dp.test',
      client: client,
    )!;
    await expectLater(m({}), throwsStateError);
    await expectLater(p('Unit 1', '{}'), throwsStateError);
    expect(calls, 0);
  });

  test('进度上传带 Bearer，令牌每次现取', () async {
    final auths = <String?>[];
    var token = 'a';
    final p = createProgressUploader(
      userId: () => 'u1',
      baseUrl: 'https://dp.test',
      sessionToken: () => token,
      client: MockClient((r) async {
        auths.add(r.headers['Authorization']);
        return http.Response('', 200);
      }),
    )!;
    await p('Unit 1', '{"xp":1}');
    token = 'b';
    await p('Unit 1', '{"xp":2}');
    expect(auths, ['Bearer a', 'Bearer b']);
  });

  test(
    'minor-state 与 playtime-config 带 X-Lelexue-Session-Token，无令牌不发',
    () async {
      final seen = <Map<String, String>>[];
      final client = MockClient((r) async {
        seen.add(r.headers);
        return http.Response('{"minor":false}', 200);
      });
      final minor = httpMinorStateTransport(
        baseUrl: Uri.parse('https://id.test'),
        client: client,
        sessionToken: () => 'tk',
      );
      await minor('u1');
      expect(seen.single['X-Lelexue-Session-Token'], 'tk');
      expect(seen.single.containsKey('Authorization'), isFalse);

      final noTok = httpMinorStateTransport(
        baseUrl: Uri.parse('https://id.test'),
        client: client,
        sessionToken: () => null,
      );
      await expectLater(noTok('u1'), throwsStateError);

      final src = createPlaytimeConfigSource(
        baseUrl: 'https://id.test',
        store: InMemoryPlaytimeStore(),
        sessionToken: () => 'tk2',
        client: MockClient((r) async {
          seen.add(r.headers);
          return http.Response(
            '{"dailyLimitMinutes":40,"reminderLeadMinutes":5}',
            200,
          );
        }),
      )!;
      await src.load(UserId('u1'));
      expect(seen.last['X-Lelexue-Session-Token'], 'tk2');
      expect(seen.length, 2);
    },
  );

  testWidgets('从 entry.dart 进入时挂载进度上传', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('stu-001'),
          subject: SubjectCode.english,
          onExit: () {},
          sessionToken: () => 'tok',
        ),
      ),
    );
    await tester.pump();
    final scope = tester.widget<ProgressSyncScope>(
      find.byType(ProgressSyncScope),
    );
    expect(scope.userId(), 'stu-001');
  });
}
