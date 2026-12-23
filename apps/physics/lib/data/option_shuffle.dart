// 选项排布（PH-IN-62）：数据里答案多放在前几项，解析处按题 id 固定种子洗牌并重映射答案下标。
import 'dart:math';

/// 按 [seedKey]（题 id 或题干）做确定性洗牌，返回新选项与重映射后的答案下标；
/// 同一题每次顺序相同。答案越界或选项少于 2 项时原样返回。
({List<String> options, int answer}) shuffleOptions(
  String seedKey,
  List<String> options,
  int answer, {
  int? slot,
}) {
  if (answer < 0 || answer >= options.length || options.length < 2) {
    return (options: options, answer: answer);
  }
  var seed = 29;
  for (final c in seedKey.codeUnits) {
    seed = (seed * 31 + c) & 0x7fffffff;
  }
  final idx = List<int>.generate(options.length, (i) => i)
    ..shuffle(Random(seed));
  var pos = idx.indexOf(answer);
  // PH-IN-67：指定 [slot] 时把答案换到该位置（学页按序号轮换，保证各位置占比均匀）。
  if (slot != null && options.length >= 3) {
    final t = slot % options.length;
    final tmp = idx[t];
    idx[t] = idx[pos];
    idx[pos] = tmp;
    pos = t;
  }
  return (options: [for (final i in idx) options[i]], answer: pos);
}
