// 选项排布（PH-IN-62）：数据里答案多放在前几项，解析处按题 id 固定种子洗牌并重映射答案下标。
import 'dart:math';

/// 按 [seedKey]（题 id 或题干）做确定性洗牌，返回新选项与重映射后的答案下标；
/// 同一题每次顺序相同。答案越界或选项少于 2 项时原样返回。
({List<String> options, int answer}) shuffleOptions(
  String seedKey,
  List<String> options,
  int answer,
) {
  if (answer < 0 || answer >= options.length || options.length < 2) {
    return (options: options, answer: answer);
  }
  var seed = 29;
  for (final c in seedKey.codeUnits) {
    seed = (seed * 31 + c) & 0x7fffffff;
  }
  final idx = List<int>.generate(options.length, (i) => i)
    ..shuffle(Random(seed));
  return (
    options: [for (final i in idx) options[i]],
    answer: idx.indexOf(answer),
  );
}
