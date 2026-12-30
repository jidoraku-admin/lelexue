import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/feedback_entry.dart' as en;
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/feedback_wiring.dart';
import 'package:shared/feedback/feedback.dart';

FeedbackSubmission _sub() => FeedbackSubmission(
      role: FeedbackRole.student,
      context: FeedbackContext(
          subject: 'english', targetKind: FeedbackTargetKind.game, targetId: 'g1'),
      type: FeedbackType.correction,
      wrongTarget: 'ans',
      wrongKind: FeedbackWrongKind.wrongAnswer,
      expected: feedbackUnsure,
    );

Future<AuthController> _loggedIn() async {
  final mock = MockClient((r) async => http.Response(
      jsonEncode({
        'userId': 's1',
        'kind': 'STUDENT',
        'sessionToken': 'tok-1',
        'expiresAt': '2099-01-01T00:00:00Z',
      }),
      200));
  final auth = AuthController(HttpAuthClient(baseUrl: '/api/identity', client: mock));
  await auth.login(type: 'student', loginName: 's1', password: 'x');
  return auth;
}

void main() {
  test('反馈服务地址：去掉 /api/identity，相对地址按页面站点解析', () {
    final page = Uri.parse('https://lelexue.jidoraku.com/#/x');
    expect(feedbackBaseUri('/api/identity', page: page).toString(),
        'https://lelexue.jidoraku.com');
    expect(
        feedbackBaseUri('https://api.example.com/api/identity', page: page)
            .toString(),
        'https://api.example.com');
    expect(
        feedbackBaseUri('https://api.example.com/p/api/identity/', page: page)
            .toString(),
        'https://api.example.com/p');
  });

  test('提交会真的发出去：带会话令牌、路径正确；失败状态如实返回', () async {
    final auth = await _loggedIn();
    final calls = <http.Request>[];
    var status = 201;
    final client = buildFeedbackClient(
      auth,
      '/api/identity',
      page: Uri.parse('https://lelexue.jidoraku.com/'),
      client: MockClient((r) async {
        calls.add(r);
        return http.Response('{}', status);
      }),
    );
    expect(await client.submit(_sub()), FeedbackResult.ok);
    expect(calls.single.url.toString(),
        'https://lelexue.jidoraku.com/api/identity/feedback');
    expect(calls.single.headers['X-Lelexue-Session-Token'], 'tok-1');
    status = 500;
    expect(await client.submit(_sub()), FeedbackResult.failed);
    status = 429;
    expect(await client.submit(_sub()), FeedbackResult.rateLimited);
  });

  test('没登录时提交返回失败，不发请求', () async {
    final auth = AuthController(HttpAuthClient(baseUrl: '/api/identity'));
    var sent = 0;
    final client = buildFeedbackClient(auth, '/api/identity',
        page: Uri.parse('https://x.com/'),
        client: MockClient((r) async {
          sent++;
          return http.Response('{}', 201);
        }));
    expect(await client.submit(_sub()), FeedbackResult.failed);
    expect(sent, 0);
  });

  test('installFeedbackClients 把客户端装进五科', () {
    final fake = FakeFeedbackClient();
    installFeedbackClients(fake);
    expect(en.englishFeedbackClient, isA<VersionedFeedbackClient>());
    expect(identical((en.englishFeedbackClient as VersionedFeedbackClient).inner, fake),
        isTrue);
  });

  test('提交时补上网站版本，其余字段不变；已带版本的不覆盖', () async {
    final fake = FakeFeedbackClient();
    final v = VersionedFeedbackClient(fake, version: 'abc123');
    await v.submit(FeedbackSubmission(
      role: FeedbackRole.student,
      context: FeedbackContext(
          subject: 'math',
          targetKind: FeedbackTargetKind.game,
          targetId: 'g9',
          unit: '1',
          lesson: '2',
          sceneId: 's1',
          recentOps: const ['a', 'b']),
      type: FeedbackType.correction,
      wrongTarget: '答案',
      wrongKind: FeedbackWrongKind.values.first,
      expected: '5',
    ));
    final s = fake.submitted.single;
    expect(s.context.appVersion, 'abc123');
    expect(
        [s.context.subject, s.context.targetId, s.context.unit, s.context.lesson,
         s.context.sceneId, s.context.recentOps.join(), s.expected],
        ['math', 'g9', '1', '2', 's1', 'ab', '5']);
    await v.submit(FeedbackSubmission(
      role: FeedbackRole.student,
      context: FeedbackContext(
          subject: 'math', targetKind: FeedbackTargetKind.game, targetId: 'g',
          appVersion: 'old'),
      type: FeedbackType.rating,
    ));
    expect(fake.submitted.last.context.appVersion, 'old');
  });
}
