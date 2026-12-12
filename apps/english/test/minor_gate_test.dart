import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/minor_mode.dart';
import 'package:lelexue_english/ui/minor_gate.dart';
import 'package:lelexue_english/ui/minor_mode_scope.dart';

Widget host(MinorStateTransport? t) => Directionality(
  textDirection: TextDirection.ltr,
  child: MinorModeScope(
    userId: 'u1',
    transport: t,
    child: const MinorGate(
      feature: GatedFeature.social,
      fallback: Text('closed'),
      child: Text('open'),
    ),
  ),
);

void main() {
  testWidgets('读取前与读取失败：社交入口关闭', (tester) async {
    await tester.pumpWidget(host((_) async => throw StateError('x')));
    expect(find.text('closed'), findsOneWidget);
    await tester.pump();
    expect(find.text('closed'), findsOneWidget);
    expect(find.text('open'), findsNothing);
  });

  testWidgets('未成年人：下发 no_social 时关闭', (tester) async {
    await tester.pumpWidget(
      host(
        (_) async => {
          'minor': true,
          'restrictions': ['no_social'],
        },
      ),
    );
    await tester.pump();
    expect(find.text('closed'), findsOneWidget);
  });

  testWidgets('成年人：入口开放', (tester) async {
    await tester.pumpWidget(host((_) async => {'minor': false}));
    await tester.pump();
    expect(find.text('open'), findsOneWidget);
  });
}
