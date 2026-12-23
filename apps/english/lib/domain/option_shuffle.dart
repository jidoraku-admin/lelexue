import 'dart:math';

/// 选项排布（EN-T-362）：按种子（题 id 或题干）固定洗牌，并重算答案下标。
/// 同一题每次加载顺序不变；只改排布，不改题意。
({List<String> options, int answerIndex}) shuffleOptions(
  String seed,
  List<String> options,
  int answerIndex,
) {
  if (options.length < 2 || answerIndex < 0 || answerIndex >= options.length) {
    return (options: options, answerIndex: answerIndex);
  }
  var h = 0x811c9dc5;
  for (final u in seed.codeUnits) {
    h = ((h ^ u) * 0x01000193) & 0x7fffffff;
  }
  final order = List<int>.generate(options.length, (i) => i)
    ..shuffle(Random(h));
  return (
    options: [for (final i in order) options[i]],
    answerIndex: order.indexOf(answerIndex),
  );
}
