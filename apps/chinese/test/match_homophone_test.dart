import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/match_session.dart';
import 'package:shared/game_kit/game_kit.dart';

// 同音字（激、击都读 jī）：点任一块 jī 都算配对成功，配完后两块都被占用。

void main() {
  test('同音字：激配到击那块 jī 也算对，随后击配剩下的那块', () {
    final answers = <GameAnswer>[];
    final cfg = MatchConfig(
      pairs: [
        (GameItem(id: 'a', prompt: '激'), GameItem(id: 'a', prompt: 'jī')),
        (GameItem(id: 'b', prompt: '击'), GameItem(id: 'b', prompt: 'jī')),
        (GameItem(id: 'c', prompt: '妙'), GameItem(id: 'c', prompt: 'miào')),
      ],
      onAnswer: answers.add,
    );
    // 右侧顺序：击的 jī、激的 jī、miào
    final s = MatchSession(cfg, rightOrder: const [1, 0, 2]);
    expect(s.rightItems.map((e) => e.id), ['b', 'a', 'c']);
    s.tap(MatchSide.left, 0); // 激
    expect(s.tap(MatchSide.right, 0), MatchOutcome.correct); // 点了击那块
    expect(s.isMatched('a'), isTrue);
    // 点中的位置现在放的是激自己的牌，已配上。
    expect(s.rightItems[0].id, 'a');
    s.tap(MatchSide.left, 1); // 击
    expect(s.tap(MatchSide.right, 1), MatchOutcome.correct);
    expect(s.isMatched('b'), isTrue);
    expect(answers.map((e) => e.correct), [true, true]);
  });

  test('不同音仍判错', () {
    final cfg = MatchConfig(
      pairs: [
        (GameItem(id: 'a', prompt: '激'), GameItem(id: 'a', prompt: 'jī')),
        (GameItem(id: 'c', prompt: '妙'), GameItem(id: 'c', prompt: 'miào')),
      ],
      onAnswer: (_) {},
    );
    final s = MatchSession(cfg, rightOrder: const [0, 1]);
    s.tap(MatchSide.left, 0);
    expect(s.tap(MatchSide.right, 1), MatchOutcome.wrong);
  });
}
