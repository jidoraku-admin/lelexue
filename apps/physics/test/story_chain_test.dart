import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/concept_player.dart';
import 'package:lelexue_physics/story/echo_story.dart';
import 'package:lelexue_physics/story/race_story.dart';
import 'package:lelexue_physics/story/story_chain.dart';

void main() {
  Future<void> pump(WidgetTester t, void Function(bool) done) => t.pumpWidget(
      MaterialApp(home: Scaffold(body: StoryChain(service: storyServiceFor(), onFinished: done))));

  testWidgets('段间自动串联，播完回调 skipped=false', (t) async {
    bool? skipped;
    await pump(t, (s) => skipped = s);
    expect(find.textContaining('1 / 5'), findsOneWidget);
    for (var i = 0; i < raceStory.length; i++) {
      for (final sh in raceStory[i].shots) {
        await t.pump(Duration(seconds: sh.seconds));
      }
    }
    expect(skipped, isFalse);
  });

  testWidgets('跳过结束整条故事，不报错', (t) async {
    bool? skipped;
    await pump(t, (s) => skipped = s);
    await t.pump(const Duration(seconds: 8));
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    expect(skipped, isTrue);
  });

  testWidgets('第一段播完进入第二段', (t) async {
    await pump(t, (_) {});
    for (final sh in raceStory[0].shots) {
      await t.pump(Duration(seconds: sh.seconds));
    }
    await t.pump();
    expect(find.textContaining('2 / 5'), findsOneWidget);
    expect(find.byType(ConceptPlayer), findsOneWidget);
  });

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
