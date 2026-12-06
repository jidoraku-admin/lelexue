import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/av_safety.dart';
import 'package:lelexue_english/domain/opening_animation.dart';
import 'package:lelexue_english/domain/story_player.dart';

void main() {
  test('开场约 30 秒且默认规格通过验收', () {
    expect(openingSegment.total, const Duration(seconds: 30));
    expect(validateOpening(const OpeningSpec()), isEmpty);
  });

  test('闪烁超限、不可跳过、休息提示不可关闭均被发现', () {
    final issues = validateOpening(
      const OpeningSpec(
        effects: [EffectSpec(name: 'flash', flashesPerSecond: 5)],
        skippable: false,
        restReminderDismissible: false,
      ),
    );
    expect(issues.length, 3);
  });

  test('时长超范围被发现', () {
    final issues = validateOpening(
      const OpeningSpec(
        segment: StorySegment(
          title: 'x',
          cues: [
            SubtitleCue(
              shot: 'a',
              duration: Duration(seconds: 90),
              en: 'a',
              zh: 'b',
            ),
          ],
        ),
      ),
    );
    expect(issues.any((s) => s.contains('总时长')), isTrue);
  });

  test('播放器可跳过、替换玩家名、不计分', () {
    final p = createOpeningPlayer(playerName: '乐乐');
    while (p.currentCue!.shot != 'open-4') {
      p.next();
    }
    expect(p.currentCue!.zh, contains('乐乐'));
    p.skipAll();
    expect(p.isFinished, isTrue);
    expect(p.score, 0);
  });
}
