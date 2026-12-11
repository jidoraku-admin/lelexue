import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/analytics_upload.dart';
import 'package:lelexue_english/domain/http_analytics_transport.dart';

void main() {
  final base = Uri.parse('https://dp.example.test/');
  final payload = <String, Object?>{
    'eventId': 'en-u1-abc',
    'userId': 'u1',
    'subject': 'english',
    'type': 'x',
  };

  Future<UploadOutcome> run(MockClient m) =>
      HttpAnalyticsTransport(baseUrl: base, client: m).send(payload);

  Future<UploadOutcome> status(int code, String body) =>
      run(MockClient((_) async => http.Response(body, code)));

  test('POST 到接收入口，请求体即载荷', () async {
    late http.Request seen;
    final o = await run(
      MockClient((r) async {
        seen = r;
        return http.Response('{"outcome":"accepted"}', 200);
      }),
    );
    expect(o, UploadOutcome.accepted);
    expect(seen.method, 'POST');
    expect(
      seen.url.toString(),
      'https://dp.example.test/api/data-platform/analytics/events',
    );
    expect(jsonDecode(seen.body), payload);
  });

  test('状态码映射：duplicate、400、503、404、非 JSON 200', () async {
    expect(
      await status(200, '{"outcome":"duplicate"}'),
      UploadOutcome.duplicate,
    );
    expect(await status(400, '{"outcome":"rejected"}'), UploadOutcome.rejected);
    expect(await status(503, '{"outcome":"retry"}'), UploadOutcome.retry);
    expect(await status(404, ''), UploadOutcome.retry);
    expect(await status(200, 'ok'), UploadOutcome.accepted);
  });

  test('网络异常与超时按 retry，不抛错', () async {
    expect(
      await run(MockClient((_) async => throw http.ClientException('down'))),
      UploadOutcome.retry,
    );
    final slow = HttpAnalyticsTransport(
      baseUrl: base,
      timeout: const Duration(milliseconds: 10),
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      }),
    );
    expect(await slow.send(payload), UploadOutcome.retry);
  });

  test('地址未配置或非法时不创建传输层', () {
    expect(createAnalyticsTransport(baseUrl: ''), isNull);
    expect(createAnalyticsTransport(baseUrl: 'ftp://x.test'), isNull);
    expect(createAnalyticsTransport(baseUrl: 'not a url'), isNull);
    expect(
      createAnalyticsTransport(baseUrl: 'https://dp.example.test'),
      isNotNull,
    );
  });
}
