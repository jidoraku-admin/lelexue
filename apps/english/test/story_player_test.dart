import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/story_player.dart';

StorySegment seg(String t, int n) => StorySegment(
  title: t,
  cues: [
    for (var i = 1; i <= n; i++)
      SubtitleCue(
        shot: '$t-$i',
        duration: const Duration(seconds: 5),
        en: 'Hi, ___!',
        zh: '嗨，___！',
      ),
  ],
);

void main() {
  test('逐镜推进，段末进入下一段，最后完成', () {
    final p = StoryPlayer([seg('1', 2), seg('2', 1)]);
    expect(p.currentCue!.shot, '1-1');
    p.next();
    expect(p.currentCue!.shot, '1-2');
    p.next();
    expect(p.segmentIndex, 1);
    p.next();
    expect(p.isFinished, isTrue);
    expect(p.seenSegments, {0, 1});
  });

  test('可随时跳过本段与整个故事', () {
    final p = StoryPlayer([seg('1', 3), seg('2', 3)]);
    p.skipSegment();
    expect(p.segmentIndex, 1);
    p.skipAll();
    expect(p.isFinished, isTrue);
    expect(p.seenSegments, {0, 1});
  });

  test('播完后可重看任一段', () {
    final p = StoryPlayer([seg('1', 1), seg('2', 1)])..skipAll();
    p.replaySegment(0);
    expect(p.isFinished, isFalse);
    expect(p.currentCue!.shot, '1-1');
    expect(() => p.replaySegment(5), throwsRangeError);
  });

  test('玩家名替换双语字幕占位', () {
    final p = StoryPlayer([seg('1', 1)], playerName: 'Amy');
    expect(p.currentCue!.en, 'Hi, Amy!');
    expect(p.currentCue!.zh, '嗨，Amy！');
  });

  test('不计分且段末不弹题', () {
    final p = StoryPlayer([seg('1', 1)])..next();
    expect(p.score, 0);
    expect(p.showsQuizAtSegmentEnd, isFalse);
    expect(seg('1', 3).total, const Duration(seconds: 15));
  });
}
