import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/screen_time_limit.dart';
import 'package:lelexue_english/ui/screen_time_scope.dart';
import 'package:material_ui/material_ui.dart';

Widget _app({required bool enabled, ScreenTimeConfig? cfg}) => MaterialApp(
  home: ScreenTimeScope(
    enabled: enabled,
    tick: const Duration(minutes: 1),
    configProvider: cfg == null ? null : () => cfg,
    child: const Scaffold(body: Text('content')),
  ),
);

void main() {
  const cfg = ScreenTimeConfig(
    dailyLimit: Duration(minutes: 3),
    warnBefore: Duration(minutes: 1),
  );

  testWidgets('未启用时不提醒', (t) async {
    await t.pumpWidget(_app(enabled: false, cfg: cfg));
    await t.pump(const Duration(minutes: 5));
    expect(find.byKey(const Key('screenTimeBanner')), findsNothing);
    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('未配置上限时不提醒', (t) async {
    await t.pumpWidget(_app(enabled: true));
    await t.pump(const Duration(minutes: 5));
    expect(find.byKey(const Key('screenTimeBanner')), findsNothing);
  });

  testWidgets('预告、超限，可关闭且内容保留', (t) async {
    await t.pumpWidget(_app(enabled: true, cfg: cfg));
    await t.pump(const Duration(minutes: 2));
    expect(find.textContaining('快到'), findsOneWidget);
    await t.tap(find.byKey(const Key('screenTimeDismiss')));
    await t.pump();
    expect(find.byKey(const Key('screenTimeBanner')), findsNothing);
    await t.pump(const Duration(minutes: 1));
    expect(find.textContaining('已经到'), findsOneWidget);
    expect(find.text('content'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
