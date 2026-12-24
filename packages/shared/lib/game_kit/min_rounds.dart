/// 每个游戏的最少题量校验（S-73-c ②，总监 12-24 试玩：每个游戏至少 4–5 题）。
///
/// 只做校验：各科把「游戏编号 → 实际题数」交进来，框架列出不足的游戏，
/// 清单交各科补题（以替换原选择题为准，不增加该课练习总量）。不认识学科。
library game_kit_min_rounds;

import 'game_kit.dart';

/// 每个游戏的最少题数（硬性下限）。
const int kMinGameRounds = 4;

/// 建议题数（5）：可作为 [validateMinGameRounds] 的 min 取更严的口径。
const int kRecommendedGameRounds = 5;

/// 一个题量不足的游戏。
class GameRoundShortfall {
  const GameRoundShortfall({
    required this.gameId,
    required this.rounds,
    required this.min,
  });

  final String gameId;
  final int rounds;
  final int min;

  /// 还差几题。
  int get missing => min - rounds;

  @override
  String toString() => '$gameId：$rounds 题，至少 $min 题，差 $missing 题';
}

/// 一份配置在一局里算几题：配对按对数、下落按目标数、出牌按手牌数；
/// 猜测、拖拽搭建、排序各自是单题。
int roundsOfConfig(GameMechanicConfig config) => switch (config) {
      MatchConfig c => c.pairs.length,
      FallingChoiceConfig c => c.targets.length,
      CardPlayConfig c => c.hand.length,
      GuessConfig _ => 1,
      DragBuildConfig _ => 1,
      SortConfig _ => 1,
    };

/// 校验各游戏题数，返回不足 [min] 题的游戏（按 gameId 排序，输出稳定）。
/// [roundsByGame] 的值是该游戏实际可玩的题数；负数按 0 处理。
List<GameRoundShortfall> validateMinGameRounds(
  Map<String, int> roundsByGame, {
  int min = kMinGameRounds,
}) {
  if (min < 1) throw ArgumentError.value(min, 'min', '必须 ≥ 1');
  return [
    for (final e in roundsByGame.entries)
      if (e.value < min)
        GameRoundShortfall(
          gameId: e.key,
          rounds: e.value < 0 ? 0 : e.value,
          min: min,
        ),
  ]..sort((a, b) => a.gameId.compareTo(b.gameId));
}

/// 把不足清单写成交各科的文字清单；全部达标返回空串。
String formatShortfalls(List<GameRoundShortfall> shortfalls) =>
    shortfalls.map((s) => '- $s').join('\n');
