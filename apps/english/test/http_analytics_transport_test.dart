import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/analytics_upload.dart';
import 'package:lelexue_english/domain/http_analytics_transport.dart';

void main() {
  final base = Uri.parse('https://api.example.test/');
  const payload = <String, Object?>{'eventId': 'en-u1-x', 'userId': 'u1'};

  HttpAnalyticsTransport make(MockClient m) =>
      HttpAnalyticsTransport(baseUrl: base, client: m);

  test('POST 到默认路径，请求体为载荷 JSON', () async {
    late http.Request seen;
    final t = make(
      MockClient((r) async {
        seen = r;
        return http.Response('{"outcome":"accepted"}', 200);
      }),
    );
    expect(await t.send(payload), UploadOutcome.accepted);
    expect(seen.method, 'POST');
    expect(seen.url.toString(), 'https://api.example.test/api/analytics/events');
    expect(jsonDecode(seen.body), payload);
  });

  test('200 duplicate → duplicate', () async {
    final t = make(
      MockClient((_) async => http.Response('{"outcome":"duplicate"}', 200)),
    );
    expect(await t.send(payload), UploadOutcome.duplicate);
  });

  test('400 → rejected；503、500 → retry', () async {
    expect(
      await make(MockClient((_) async => http.Response('', 400))).send(payload),
      UploadOutcome.rejected,
    );
    expect(
      await make(MockClient((_) async => http.Response('', 503))).send(payload),
      UploadOutcome.retry,
    );
    expect(
      await make(MockClient((_) async => http.Response('', 500))).send(payload),
      UploadOutcome.retry,
    );
  });

  test('网络异常与超时 → retry，不抛错', () async {
    expect(
      await make(MockClient((_) async => throw Exception('offline')))
          .send(payload),
      UploadOutcome.retry,
    );
    final slow = HttpAnalyticsTransport(
      baseUrl: base,
      timeout: const Duration(milliseconds: 10),
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('', 200);
      }),
    );
    expect(await slow.send(payload), UploadOutcome.retry);
  });

  test('path 可覆盖', () async {
    late Uri seen;
    final t = HttpAnalyticsTransport(
      baseUrl: base,
      path: '/v1/a',
      client: MockClient((r) async {
        seen = r.url;
        return http.Response('', 200);
      }),
    );
    await t.send(payload);
    expect(seen.path, '/v1/a');
  });
}
