import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/concept_player.dart';
import 'package:lelexue_physics/concept/k1_ruler_shots.dart';
import 'package:lelexue_physics/main.dart';

Widget _player(void Function(bool) onFinished) => MaterialApp(
    home: Scaffold(
        body: ConceptPlayer(
            segment: k1RulerSegment,
            animationKey: k1AnimationKey,
            service: k1ServiceFor(),
            onFinished: onFinished)));

void main() {
  testWidgets('按镜头时长逐镜头播放，播完回调 skipped=false', (t) async {
    bool? skipped;
    await t.pumpWidget(_player((s) => skipped = s));
    expect(find.text('占位 K1-S0'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    expect(find.text('占位 K1-S1'), findsOneWidget);
    await t.pump(const Duration(seconds: 44));
    expect(skipped, false);
  });

  testWidgets('跳过立即结束，skipped=true', (t) async {
    bool? skipped;
    await t.pumpWidget(_player((s) => skipped = s));
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    expect(skipped, true);
  });

  testWidgets('P1 引导可打开讲解动画、跳过后仍可作答', (t) async {
    await t.pumpWidget(const PhysicsFirstSliceApp());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('concept-k1-open')));
    await t.pump();
    expect(find.text('占位 K1-S0'), findsOneWidget);
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    await t.tap(find.text('知道了'));
    await t.pump();
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);
  });
}
