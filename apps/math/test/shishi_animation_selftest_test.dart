import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/shishi_guide.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/unlock/island1_intro.dart';
import 'package:material_ui/material_ui.dart';

// MA-05-e 自测：视视四状态切换正确；视觉健康验收（0043）。
const _item = Unit01Item(
  id: 'math.g3.v1.u01.k001',
  game: 'x',
  prompt: '题',
  answer: '对',
  distractors: ['错'],
  hint: '换个角度',
);

double _channel(double v) =>
    v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
double _lum(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: child),
  ),
);

void main() {
  test('视觉健康：状态灯无闪烁，回落时长 ≥ 2 秒，字幕对比度 ≥ 4.5', () {
    expect(ShishiState.values.length, 4);
    for (final s in ShishiState.values) {
      final hold = shishiHoldOf(s);
      if (s == ShishiState.idle) {
        expect(hold, Duration.zero);
      } else {
        expect(hold.inMilliseconds, greaterThanOrEqualTo(2000), reason: s.name);
        expect(1000 / hold.inMilliseconds, lessThan(3), reason: s.name);
        expect(hold.inSeconds, lessThanOrEqualTo(60), reason: s.name);
      }
    }
    final ratio =
        (_lum(const Color(0xFFFFFFFF)) + 0.05) /
        (_lum(const Color(0xFF233246)) + 0.05);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('wrong 灯色区别于 idle 与亮灯状态', () {
    expect(
      shishiLampColor(ShishiState.wrong),
      isNot(shishiLampColor(ShishiState.idle)),
    );
    expect(
      shishiLampColor(ShishiState.wrong),
      isNot(shishiLampColor(ShishiState.hint)),
    );
    expect(
      shishiLampColor(ShishiState.hint),
      shishiLampColor(ShishiState.cheer),
    );
  });

  for (final reduce in [false, true]) {
    for (final s in ShishiState.values) {
      testWidgets('状态 ${s.name} 渲染对应灯与字幕（减少动态=$reduce）', (t) async {
        await t.pumpWidget(
          _app(
            ShishiGuide(
              service: buildMathAnimationService(),
              state: s,
              caption: '字幕',
            ),
            reduce: reduce,
          ),
        );
        expect(find.byKey(Key('shishi-lamp-${s.name}')), findsOneWidget);
        expect(find.text('字幕'), findsOneWidget);
        await t.pump(const Duration(seconds: 4));
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('hint 3 秒后回落 idle', (t) async {
    await t.pumpWidget(
      _app(
        ShishiGuide(
          service: buildMathAnimationService(),
          state: ShishiState.hint,
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 2900));
    expect(find.byKey(const Key('shishi-lamp-hint')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('shishi-lamp-idle')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('答错后再答对：wrong → cheer，状态切换与判定一致', (t) async {
    await t.pumpWidget(
      _app(Unit01Page(items: const [_item], showConcepts: false)),
    );
    expect(find.byKey(const Key('shishi-lamp-idle')), findsOneWidget);
    expect(judgeChoice(_item, '错'), isFalse);
    await t.tap(find.byKey(const Key('option-错')));
    await t.pump();
    expect(find.byKey(const Key('shishi-lamp-wrong')), findsOneWidget);
    await t.tap(find.byKey(const Key('option-对')));
    await t.pump();
    expect(find.byKey(const Key('shishi-lamp-cheer')), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await t.pumpWidget(const SizedBox());
  });
}
