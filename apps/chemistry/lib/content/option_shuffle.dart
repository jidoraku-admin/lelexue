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

/// 均衡放置：正确项放在 [slot] % 选项数 的位置，其余选项按 [id] 固定种子洗牌。
/// 用于选项少、样本小的场景（如学页小检查），保证位置分布不偏。
ShuffledOptions placeOptions(
  String id,
  List<String> options,
  int answerIndex,
  int slot,
) {
  final others = <String>[
    for (var i = 0; i < options.length; i++)
      if (i != answerIndex) options[i],
  ]..shuffle(Random(_seedOf(id)));
  final at = slot % options.length;
  return ShuffledOptions([
    ...others.take(at),
    options[answerIndex],
    ...others.skip(at),
  ], at);
}

/// 位置均衡器：按已放置次数挑最少的位置（并列从偏移起点算），使正确项位置分布尽量均匀。
class SlotBalancer {
  SlotBalancer([this.offset = 0]);

  /// 并列时的起点偏移（如单元号），避免各单元都从第 1 项开始。
  final int offset;
  final List<int> _used = [0, 0, 0, 0, 0, 0];

  int next(int optionCount) {
    var best = offset % optionCount;
    for (var k = 1; k < optionCount; k++) {
      final i = (offset + k) % optionCount;
      if (_used[i] < _used[best]) best = i;
    }
    _used[best]++;
    return best;
  }
}
