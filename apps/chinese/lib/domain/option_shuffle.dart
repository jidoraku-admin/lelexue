// CH-121：学习关小检查、阅读选择题的选项按固定种子洗牌，并重映射答案下标。
import 'package:shared/game_kit/game_kit.dart';

import 'textbook_point_adapter.dart' show shuffledById;

/// 按 [seed] 固定洗牌 [options]，返回新顺序及原答案在新顺序中的下标。同一 seed 每次结果一致。
({List<String> options, int answerIndex}) shuffleOptions(
  String seed,
  List<String> options,
  int answerIndex,
) {
  final raw = [
    for (var i = 0; i < options.length; i++)
      GameItem(id: '$i', prompt: options[i]),
  ];
  final out = shuffledById(seed, raw);
  return (
    options: [for (final o in out) o.prompt],
    answerIndex: out.indexWhere((o) => o.id == '$answerIndex'),
  );
}
