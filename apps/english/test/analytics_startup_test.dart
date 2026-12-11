import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:lelexue_english/data/analytics_startup.dart';

Widget _wrap(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

void main() {
  test('地址未配置或非法时不创建上报端', () {
    expect(createAnalyticsUploader(baseUrl: ''), isNull);
    expect(createAnalyticsUploader(baseUrl: 'ftp://x'), isNull);
    expect(
      createAnalyticsUploader(baseUrl: 'https://dp.example.com'),
      isNotNull,
    );
  });

  testWidgets('启动时上报不抛错，未配置时直接显示子页面', (tester) async {
    final up = createAnalyticsUploader(
      baseUrl: 'https://dp.example.com',
      client: MockClient((r) async => http.Response('{}', 200)),
    );
    await tester.pumpWidget(
      _wrap(
        AnalyticsFlushScope(
          uploader: up,
          userId: () => 'u1',
          child: const Text('ok'),
        ),
      ),
    );
    expect(find.text('ok'), findsOneWidget);
    await tester.pumpWidget(
      _wrap(
        AnalyticsFlushScope(
          uploader: null,
          userId: () => null,
          child: const Text('ok2'),
        ),
      ),
    );
    expect(find.text('ok2'), findsOneWidget);
  });
}
