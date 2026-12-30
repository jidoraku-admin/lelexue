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

  group('没发出去的反馈：存本机、自动重发', () {
    IdentityFeedbackClient mk(
      MemoryFeedbackOutbox box,
      List<int> statuses,
      List<String> bodies, {
      String? who = 'u1',
      bool throwing = false,
    }) => IdentityFeedbackClient(
      baseUrl: Uri.parse('https://x.test'),
      sessionToken: () => 't',
      outbox: box,
      owner: () => who,
      httpPost: (u, h, b) async {
        bodies.add(b);
        if (throwing) throw Exception('offline');
        return (status: statuses.isEmpty ? 201 : statuses.removeAt(0), body: '');
      },
    );

    test('断网：存起来并返回 queued；网络恢复后 flush 发出并清空', () async {
      final box = MemoryFeedbackOutbox();
      final bodies = <String>[];
      var offline = true;
      final c = IdentityFeedbackClient(
        baseUrl: Uri.parse('https://x.test'),
        sessionToken: () => 't',
        outbox: box,
        owner: () => 'u1',
        httpPost: (u, h, b) async {
          bodies.add(b);
          if (offline) throw Exception('offline');
          return (status: 201, body: '');
        },
      );
      expect(await c.submit(_sub()), FeedbackResult.queued);
      expect(box.data['u1'], hasLength(1));
      offline = false;
      await c.flush();
      expect(box.data['u1'], isEmpty);
      expect(bodies.length, 2);
      expect(bodies.last, bodies.first);
    });

    test('服务端 500 也存；400 非敏感拒收不存（重发不会成）', () async {
      final box = MemoryFeedbackOutbox();
      expect(await mk(box, [500], []).submit(_sub()), FeedbackResult.queued);
      final box2 = MemoryFeedbackOutbox();
      expect(await mk(box2, [400], []).submit(_sub()), FeedbackResult.failed);
      expect(box2.data['u1'] ?? [], isEmpty);
    });

    test('没登录（无账号）不存，返回 failed', () async {
      final box = MemoryFeedbackOutbox();
      expect(await mk(box, [], [], who: null, throwing: true).submit(_sub()), FeedbackResult.failed);
    });

    test('flush 仍失败时保留；按账号分开，不会发到别人名下', () async {
      final box = MemoryFeedbackOutbox()..data['u2'] = ['{"x":1}'];
      final bodies = <String>[];
      final c = mk(box, [500, 500], bodies);
      await c.submit(_sub());
      expect(box.data['u1'], hasLength(1));
      await c.flush();
      expect(box.data['u1'], hasLength(1));
      expect(box.data['u2'], ['{"x":1}']);
      expect(bodies.where((b) => b == '{"x":1}'), isEmpty);
    });
  });
}
