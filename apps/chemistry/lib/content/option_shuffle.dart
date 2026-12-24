import 'package:shared/question/choice_shuffle.dart';

/// 选项洗牌（C-IN-64）：按题 id 固定种子打乱选项顺序，并重映射答案下标。
///
/// 同一题每次打开顺序一致（可复现），不同题的正确项位置散开，避免答案总在第 1 项。
class ShuffledOptions {
  const ShuffledOptions(this.options, this.answerIndex);
  final List<String> options;
  final int answerIndex;
}

ShuffledOptions shuffleOptions(
  String id,
  List<String> options,
  int answerIndex,
) {
  // 共通洗牌件（S-69-a/b）：32 位整数运算，Web 与 VM 同题同序。
  final r = shuffleChoiceOptions(
    questionId: id,
    options: options,
    answerIndexes: [answerIndex],
  );
  return ShuffledOptions(r.options, r.answerIndex);
}

/// 按 [id] 与 [salt] 稳定洗牌任意长度列表（排序题仪器架等）。
/// 共通件限 2～6 项：更长时分段（每段 ≤6）各自洗牌，再按种子整体旋转。
List<T> shuffleListStable<T>(String id, List<T> items, {int salt = 0}) {
  final n = items.length;
  if (n < 2) return List<T>.of(items);
  final out = <T>[];
  var start = 0;
  var chunk = 0;
  while (start < n) {
    var len = n - start > 6 ? 6 : n - start;
    if (n - start - len == 1) len -= 1; // 避免剩下单个元素
    final part = items.sublist(start, start + len);
    final r = shuffleChoiceOptions(
      questionId: id,
      options: List<String>.generate(len, (i) => '$i'),
      answerIndexes: const [0],
      salt: salt * 1000 + chunk,
    );
    out.addAll([for (final o in r.order) part[o]]);
    start += len;
    chunk++;
  }
  if (n > 6) {
    final k = 1 + (salt + id.codeUnits.fold<int>(0, (a, c) => a + c)) % (n - 1);
    return [...out.skip(k), ...out.take(k)];
  }
  return out;
}

/// 均衡放置：正确项放在 [slot] % 选项数 的位置，其余选项按 [id] 固定种子洗牌。
/// 用于选项少、样本小的场景（如学页小检查），保证位置分布不偏。
ShuffledOptions placeOptions(
  String id,
  List<String> options,
  int answerIndex,
  int slot,
) {
  final r = shuffleChoiceOptions(
    questionId: id,
    options: options,
    answerIndexes: [answerIndex],
  );
  final others = <String>[
    for (var i = 0; i < r.options.length; i++)
      if (i != r.answerIndex) r.options[i],
  ];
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
