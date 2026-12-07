import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/concept_player.dart';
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
}
