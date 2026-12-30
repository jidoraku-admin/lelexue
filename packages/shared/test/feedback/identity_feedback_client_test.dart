import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/feedback/feedback.dart';

FeedbackSubmission _sub() => FeedbackSubmission(
  role: FeedbackRole.student,
  context: FeedbackContext(
    subject: 'math',
    targetKind: FeedbackTargetKind.game,
    targetId: 'g1',
    sceneId: 'q3',
    recentOps: ['tap:2', 'undo'],
  ),
  type: FeedbackType.correction,
  wrongTarget: 'stem',
  wrongKind: FeedbackWrongKind.wrongAnswer,
  expected: '12',
);

IdentityFeedbackClient _client(
  int status,
  String body, {
  String? token = 't',
}) => IdentityFeedbackClient(
  baseUrl: Uri.parse('https://x.test'),
  sessionToken: () => token,
  httpPost: (u, h, b) async => (status: status, body: body),
);

void main() {
  test('请求带会话令牌与小驼峰字段，201 → ok', () async {
    late Uri uri;
    late Map<String, String> headers;
    late Map<String, dynamic> body;
    final c = IdentityFeedbackClient(
      baseUrl: Uri.parse('https://x.test/'),
      sessionToken: () => 'tok',
      httpPost: (u, h, b) async {
        uri = u;
        headers = h;
        body = jsonDecode(b) as Map<String, dynamic>;
        return (status: 201, body: '{"id":1}');
      },
    );
    expect(await c.submit(_sub()), FeedbackResult.ok);
    expect(uri.path, '/api/identity/feedback');
    expect(headers['X-Lelexue-Session-Token'], 'tok');
    expect(body['wrongTarget'], 'stem');
    expect(body['recentOps'], [
      {'type': 'tap', 'option': '2'},
      {'type': 'undo', 'option': null},
    ]);
    expect(body.containsKey('unit'), false);
  });

  test('状态码映射、无令牌、网络异常', () async {
    expect(await _client(200, '').submit(_sub()), FeedbackResult.ok);
    expect(await _client(429, 'rate_limited').submit(_sub()), FeedbackResult.rateLimited);
    expect(await _client(400, 'pii_suspected').submit(_sub()), FeedbackResult.piiSuspected);
    expect(await _client(400, 'evidence_missing').submit(_sub()), FeedbackResult.evidenceMissing);
    expect(await _client(500, '').submit(_sub()), FeedbackResult.failed);
    expect(await _client(200, '', token: null).submit(_sub()), FeedbackResult.failed);
    final boom = IdentityFeedbackClient(
      baseUrl: Uri.parse('https://x.test'),
      sessionToken: () => 't',
      httpPost: (u, h, b) async => throw StateError('net'),
    );
    expect(await boom.submit(_sub()), FeedbackResult.failed);
  });

  test('服务端不收的标识字符被规整，合规的原样', () {
    expect(IdentityFeedbackClient.wireToken('ch01-l1#1'), 'ch01-l1_1');
    expect(IdentityFeedbackClient.wireToken('learn:math.g3'), 'learn:math.g3');
    final h = IdentityFeedbackClient.wireToken('课题1 我们周围的空气')!;
    expect(RegExp(r'^[A-Za-z0-9_.:\-]{1,64}$').hasMatch(h), isTrue);
    expect(h, IdentityFeedbackClient.wireToken('课题1 我们周围的空气'));
    expect(IdentityFeedbackClient.wireToken('a' * 90)!.length, 64);
    expect(IdentityFeedbackClient.wireToken(null), isNull);
  });
}
