// PH-IN-211：第二、三章故事每个分镜进入就播放对应配音，跳过即停。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/audio/story_voice.dart';
import 'package:lelexue_physics/story/story_chain.dart';
import 'package:material_ui/material_ui.dart';

import 'support/echo_story_fixture.dart';

class _FakeVoice implements StoryVoice {
  final played = <String>[];
  int stops = 0;
  @override
  void play(String asset) => played.add(asset);
  @override
  void stop() => stops++;
  @override
  void dispose() {}
}

void main() {
  test('分镜号对应配音路径', () {
    expect(storyVoiceAsset('ch2', 'E1-S0'), 'assets/voice/ch2/e1-s0.mp3');
    expect(storyVoiceAsset('ch3', 'F1-END'), 'assets/voice/ch3/f1-end.mp3');
  });

  testWidgets('回声山谷段：逐镜头播放配音，跳过时停止', (t) async {
    final fake = _FakeVoice();
    final seg = echoStory[3];
    await t.pumpWidget(
      MaterialApp(
        home: StoryChain(
          segments: [seg],
          service: echoServiceFor(),
          animationKey: echoAnimationKey,
          voiceDir: 'ch2',
          voice: fake,
        ),
      ),
    );
    expect(fake.played, [storyVoiceAsset('ch2', seg.shots[0].state)]);
    await t.pump(Duration(seconds: seg.shots[0].seconds));
    expect(fake.played.length, 2);
    expect(fake.played[1], storyVoiceAsset('ch2', seg.shots[1].state));
    await t.tap(find.byKey(const Key('concept-skip')));
    await t.pump();
    expect(fake.stops, greaterThan(0));
  });

  testWidgets('没有 voiceDir 时不播配音', (t) async {
    final fake = _FakeVoice();
    await t.pumpWidget(
      MaterialApp(
        home: StoryChain(
          segments: [echoStory[3]],
          service: echoServiceFor(),
          animationKey: echoAnimationKey,
          voice: fake,
        ),
      ),
    );
    expect(fake.played, isEmpty);
  });
}
