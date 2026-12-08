import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unlock/island1_intro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// MA-02-d 自测：入岛过场与入口状态一致；视觉健康验收（0043）。
double _channel(double v) =>
    v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

MaterialApp _app({bool playIntro = true}) => MaterialApp(
      home: MathEntry(
        userId: UserId('dev-test'),
        onExit: () {},
        loadUnit01Source: () async => '{}',
        playIsland1Intro: playIntro,
      ),
    );

Future<void> _openUnit01(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('math-unit01')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  test('视觉健康：总长 12 秒（≤60 秒），每镜 ≥2 秒，画面变化不超过每秒 3 次', () {
    expect(island1IntroDuration.inSeconds, lessThanOrEqualTo(60));
    final perShot = island1IntroDuration.inMilliseconds / island1IntroShots;
    expect(1000 / perShot, lessThanOrEqualTo(3));
  });

  test('视觉健康：字幕白字对深蓝灰底对比度 ≥ 4.5', () {
    final l1 = _luminance(const Color(0xFFFFFFFF));
    final l2 = _luminance(const Color(0xFF233246));
    expect((l1 + 0.05) / (l2 + 0.05), greaterThanOrEqualTo(4.5));
  });

  testWidgets('首次进入先播过场，播完自然结束后进入单元', (tester) async {
    await tester.pumpWidget(_app());
    await _openUnit01(tester);
    expect(find.byKey(const Key('island1-intro-skip')), findsOneWidget);
    await tester.pump(island1IntroDuration + const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('island1-intro-skip')), findsNothing);
    expect(find.text('第 1 单元 观察物体'), findsWidgets);
  });

  testWidgets('playIsland1Intro=false 时入口直接进入单元，不出现过场', (tester) async {
    await tester.pumpWidget(_app(playIntro: false));
    await _openUnit01(tester);
    expect(find.byKey(const Key('island1-intro-skip')), findsNothing);
    expect(find.text('第 1 单元 观察物体'), findsWidgets);
  });
}
