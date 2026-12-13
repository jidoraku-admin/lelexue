// 第二章「回声山谷」动画故事串联与跳过（PH-206，0043 第 4 条：单段可跳过）。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/echo_story.dart';
import 'package:lelexue_physics/story/story_chain.dart';

void main() {
  Future<void> pumpEcho(WidgetTester t, void Function(bool) done) => t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: StoryChain(
              segments: echoStory,
              animationKey: echoAnimationKey,
              service: echoServiceFor(),
              onFinished: done))));

  testWidgets('第二章回声山谷：4 段串联播完', (t) async {
    bool? skipped;
    await pumpEcho(t, (s) => skipped = s);
    expect(find.textContaining('1 / 4'), findsOneWidget);
    for (final seg in echoStory) {
      for (final sh in seg.shots) {
        await t.pump(Duration(seconds: sh.seconds));
      }
    }
    expect(skipped, isFalse);
  });

  testWidgets('第二章故事可跳过', (t) async {
    bool? skipped;
    await pumpEcho(t, (s) => skipped = s);
    await t.pump(const Duration(seconds: 8));
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    expect(skipped, isTrue);
  });
}
