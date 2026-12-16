import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chinese/domain/http_minor_state_transport.dart';
import 'package:lelexue_chinese/domain/minor_mode.dart';
import 'package:lelexue_chinese/ui/minor_mode_scope.dart';

Widget probe(MinorStateTransport? t, void Function(MinorModePolicy) on) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: MinorModeScope(
        userId: 'u1',
        transport: t,
        child: Builder(
          builder: (c) {
            on(MinorModeScope.of(c));
            return const SizedBox();
          },
        ),
      ),
    );

void main() {
  test('传输层：路径正确，非 200 抛异常', () async {
    late Uri seen;
    final ok = httpMinorStateTransport(
      baseUrl: Uri.parse('https://id.example.com/'),
      sessionToken: () => 'tok',
      client: MockClient((r) async {
        seen = r.url;
        return http.Response('{"minor":false}', 200);
      }),
    );
    final body = await ok('u 1') as Map;
    expect(body['minor'], false);
    expect(seen.path, '/api/identity/accounts/u%201/minor-state');
    final bad = httpMinorStateTransport(
      baseUrl: Uri.parse('https://id.example.com'),
      sessionToken: () => 'tok',
      client: MockClient((r) async => http.Response('', 500)),
    );
    expect(() => bad('u1'), throwsStateError);
  });

  test('地址未配置或非法：不创建传输层', () {
    expect(createMinorStateTransport(baseUrl: ''), isNull);
    expect(createMinorStateTransport(baseUrl: 'ftp://x'), isNull);
    expect(
      createMinorStateTransport(baseUrl: 'https://id.example.com'),
      isNotNull,
    );
  });

  testWidgets('读取成功：成年人解除限制', (tester) async {
    late MinorModePolicy p;
    final adult = <String, Object?>{'minor': false};
    await tester.pumpWidget(probe((_) async => adult, (x) => p = x));
    await tester.pump();
    expect(p.active, false);
    expect(p.isAllowed(GatedFeature.social), true);
    expect(p.noticeText, isNull);
  });

  testWidgets('读取失败或未配置：按未成年人处理', (tester) async {
    late MinorModePolicy p;
    await tester.pumpWidget(
      probe((_) async => throw StateError('x'), (x) => p = x),
    );
    await tester.pump();
    expect(p.active, true);
    expect(p.isAllowed(GatedFeature.purchase), false);
    await tester.pumpWidget(probe(null, (x) => p = x));
    expect(p.active, true);
    expect(p.nightQuietEnforced, true);
  });
}
