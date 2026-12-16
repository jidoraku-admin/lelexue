import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chinese/data/mastery_sender.dart';

void main() {
  test('地址未配置或非法时返回 null', () {
    expect(createMasterySender(baseUrl: ''), isNull);
    expect(createMasterySender(baseUrl: 'ftp://x'), isNull);
    expect(createMasterySender(baseUrl: 'not a url'), isNull);
  });

  test('POST 到约定路径并带 JSON 载荷', () async {
    late http.Request got;
    final s = createMasterySender(
      baseUrl: 'https://dp.example.com/',
      sessionToken: () => 'tok-1',
      client: MockClient((r) async {
        got = r;
        return http.Response('{}', 200);
      }),
    )!;
    await s({'knowledgePointId': 'k101', 'stars': 2});
    expect(got.headers['Authorization'], 'Bearer tok-1');
    expect(got.headers.containsKey('X-Lelexue-Session-Token'), isFalse);
    expect(
      got.url.toString(),
      'https://dp.example.com/api/data-platform/mastery/events',
    );
    expect(jsonDecode(got.body)['knowledgePointId'], 'k101');
  });

  test('非 2xx 抛错以便队列重试', () async {
    final s = createMasterySender(
      baseUrl: 'https://dp.example.com',
      sessionToken: () => 'tok-1',
      client: MockClient((_) async => http.Response('', 500)),
    )!;
    expect(() => s({'a': 1}), throwsStateError);
  });

  test('无令牌不发请求（抛错保留队列）', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response('{}', 200);
    });
    final none = createMasterySender(
      baseUrl: 'https://dp.example.com',
      client: client,
    )!;
    final nullTok = createMasterySender(
      baseUrl: 'https://dp.example.com',
      sessionToken: () => null,
      client: client,
    )!;
    expect(() => none({'a': 1}), throwsStateError);
    expect(() => nullTok({'a': 1}), throwsStateError);
    expect(calls, 0);
  });
}
