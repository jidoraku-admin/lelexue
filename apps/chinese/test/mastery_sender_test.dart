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
      client: MockClient((r) async {
        got = r;
        return http.Response('{}', 200);
      }),
    )!;
    await s({'knowledgePointId': 'k101', 'stars': 2});
    expect(
      got.url.toString(),
      'https://dp.example.com/api/data-platform/mastery/events',
    );
    expect(jsonDecode(got.body)['knowledgePointId'], 'k101');
  });

  test('非 2xx 抛错以便队列重试', () async {
    final s = createMasterySender(
      baseUrl: 'https://dp.example.com',
      client: MockClient((_) async => http.Response('', 500)),
    )!;
    expect(() => s({'a': 1}), throwsStateError);
  });
}
