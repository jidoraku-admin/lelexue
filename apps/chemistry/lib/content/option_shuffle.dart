import 'dart:math';

/// 选项洗牌（C-IN-64）：按题 id 固定种子打乱选项顺序，并重映射答案下标。
///
/// 同一题每次打开顺序一致（可复现），不同题的正确项位置散开，避免答案总在第 1 项。
class ShuffledOptions {
  const ShuffledOptions(this.options, this.answerIndex);
  final List<String> options;
  final int answerIndex;
}

int _seedOf(String id) {
  // FNV-1a 32 位，跨平台稳定（不用 String.hashCode）。
  var h = 0x811c9dc5;
  for (final c in id.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h;
}

ShuffledOptions shuffleOptions(
  String id,
  List<String> options,
  int answerIndex,
) {
  final order = List<int>.generate(options.length, (i) => i)
    ..shuffle(Random(_seedOf(id)));
  return ShuffledOptions([
    for (final i in order) options[i],
  ], order.indexOf(answerIndex));
}
