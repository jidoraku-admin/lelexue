import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/story_hook.dart';

void main() {
  StoryHookState fresh() => StoryHookState(StoryHook.unit1);

  test('播到断点段停下，并给出小乐提示', () {
    final s = fresh();
    expect(s.onSegmentEnd(0), isFalse);
    expect(s.onSegmentEnd(1), isFalse);
    expect(s.onSegmentEnd(2), isTrue);
    expect(s.blocksStory, isTrue);
    expect(s.prompt, contains('这下只能靠你了'));
  });

  test('跳过也停在断点；重复到达不再触发', () {
    final s = fresh();
    expect(s.onSegmentEnd(4), isTrue);
    expect(s.onSegmentEnd(4), isFalse);
  });

  test('练习完成才解锁，未到断点时无效', () {
    final s = fresh()..onPracticeDone();
    expect(s.phase, StoryHookPhase.notReached);
    s.onSegmentEnd(2);
    s.onPracticeDone();
    expect(s.phase, StoryHookPhase.unlocked);
    expect(s.blocksStory, isFalse);
    expect(s.prompt, isNull);
  });

  test('悬念在下一次打开时才揭晓，且只揭晓一次', () {
    final s = fresh()
      ..onSegmentEnd(2)
      ..onPracticeDone();
    expect(s.onNextOpen(), isNull);
    s.onEpisodeEnd();
    expect(s.phase, StoryHookPhase.teased);
    expect(s.onNextOpen(), '明天，书包里会有什么？');
    expect(s.onNextOpen(), isNull);
  });

  test('未解锁时整集结束不留悬念；不计分', () {
    final s = fresh()..onSegmentEnd(2);
    s.onEpisodeEnd();
    expect(s.phase, StoryHookPhase.waiting);
    expect(s.score, 0);
  });
}
