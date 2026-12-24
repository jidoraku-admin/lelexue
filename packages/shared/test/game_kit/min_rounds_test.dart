import 'package:flutter_test/flutter_test.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/game_kit/min_rounds.dart';

void main() {
  void noop(GameAnswer a) {}
  const item = GameItem(id: 'a', prompt: 'a');

  test('不足 4 题的游戏被列出并排序，达标的不列', () {
    final r = validateMinGameRounds(
        {'z-game': 3, 'a-game': 0, 'ok': 4, 'ok5': 5});
    expect(r.map((e) => e.gameId), ['a-game', 'z-game']);
    expect(r.last.missing, 1);
    expect(formatShortfalls(r), contains('z-game：3 题，至少 4 题，差 1 题'));
  });

  test('负数按 0 题；全部达标返回空', () {
    expect(validateMinGameRounds({'x': -2}).single.rounds, 0);
    expect(validateMinGameRounds({'x': 4}), isEmpty);
    expect(formatShortfalls(const []), '');
  });

  test('min 可调，非法 min 报错', () {
    expect(validateMinGameRounds({'x': 4}, min: kRecommendedGameRounds),
        hasLength(1));
    expect(() => validateMinGameRounds({}, min: 0), throwsArgumentError);
  });

  test('roundsOfConfig 按配置种类计题数', () {
    expect(
      roundsOfConfig(
          MatchConfig(onAnswer: noop, pairs: [(item, item), (item, item)])),
      2,
    );
    expect(
      roundsOfConfig(FallingChoiceConfig(
          onAnswer: noop, targets: [item, item, item], distractors: [])),
      3,
    );
  });
}
