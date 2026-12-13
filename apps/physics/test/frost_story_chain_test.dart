// 第三章「雾凇工坊」动画故事串联与跳过（PH-306，0043 第 4 条：单段可跳过）。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/frost_story.dart';
import 'package:lelexue_physics/story/story_chain.dart';

void main() {
  Future<void> pumpFrost(WidgetTester t, void Function(bool) done) => t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: StoryChain(
              segments: frostStory,
              animationKey: frostAnimationKey,
              service: frostServiceFor(),
              onFinished: done))));

  testWidgets('第三章雾凇工坊：4 段串联播完', (t) async {
    bool? skipped;
    await pumpFrost(t, (s) => skipped = s);
    expect(find.textContaining('1 / 4'), findsOneWidget);
    for (final seg in frostStory) {
      for (final sh in seg.shots) {
        await t.pump(Duration(seconds: sh.seconds));
      }
    }
    expect(skipped, isFalse);
  });

  testWidgets('第三章故事可跳过', (t) async {
    bool? skipped;
    await pumpFrost(t, (s) => skipped = s);
    await t.pump(const Duration(seconds: 8));
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    expect(skipped, isTrue);
  });
}
