/// 选择题选项洗牌（S-69-a）。
///
/// 按题 id 固定种子：同一题每次顺序相同，不同题互不相关。
/// 洗牌后正确答案下标自动重映射；「以上都对」类固定位置选项可标记不动。
/// 纯 Dart，不依赖 Flutter，不改各科题库数据，由各科在读取题目处接入。
library;

/// 洗牌结果。
class ChoiceShuffleResult {
  const ChoiceShuffleResult({
    required this.options,
    required this.answerIndexes,
    required this.order,
  });

  /// 洗牌后的选项文本。
  final List<String> options;

  /// 洗牌后的正确答案下标（升序；单选只有一个）。
  final List<int> answerIndexes;

  /// order[新下标] = 原下标。
  final List<int> order;

  /// 单选时的正确答案下标。
  int get answerIndex => answerIndexes.first;
}

/// 32 位无符号乘法。拆成高低 16 位，每步乘积小于 2^48，
/// 在 Web（dart2js，int 为 double，2^53 以上丢精度）与原生上结果一致。
int _mul32(int a, int b) {
  final ah = (a >> 16) & 0xffff;
  final al = a & 0xffff;
  final bh = (b >> 16) & 0xffff;
  final bl = b & 0xffff;
  final high = (ah * bl + al * bh) & 0xffff;
  return ((high << 16) + al * bl) & 0xffffffff;
}

int _fnv1a(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = _mul32(h, 0x01000193);
  }
  return h;
}

/// 对选项洗牌。
///
/// - [questionId] 固定种子来源；[salt] 供同题需要不同排列时使用（默认 0）。
/// - [answerIndexes] 原正确答案下标（单选传一个，多选传多个）。
/// - [fixedIndexes] 固定位置的原下标，洗牌后仍留在原位。
/// - 选项数须在 2～6；下标越界、答案为空会抛 [ArgumentError]。
ChoiceShuffleResult shuffleChoiceOptions({
  required String questionId,
  required List<String> options,
  required List<int> answerIndexes,
  Set<int> fixedIndexes = const {},
  int salt = 0,
}) {
  final n = options.length;
  if (n < 2 || n > 6) {
    throw ArgumentError.value(n, 'options.length', '选项数须在 2～6');
  }
  if (answerIndexes.isEmpty) {
    throw ArgumentError.value(answerIndexes, 'answerIndexes', '至少一个正确答案');
  }
  for (final i in [...answerIndexes, ...fixedIndexes]) {
    if (i < 0 || i >= n) {
      throw ArgumentError.value(i, 'index', '下标越界');
    }
  }

  // 可移动位置：非固定项。
  final movable = <int>[
    for (var i = 0; i < n; i++)
      if (!fixedIndexes.contains(i)) i,
  ];
  final shuffled = List<int>.of(movable);

  // splitmix32 风格生成器，种子来自题 id（+salt）。
  var state = (_fnv1a(questionId) ^ _mul32(salt & 0xffffffff, 0x9e3779b1)) & 0xffffffff;
  int next() {
    state = (state + 0x9e3779b9) & 0xffffffff;
    var z = state;
    z = _mul32(z ^ (z >> 16), 0x85ebca6b);
    z = _mul32(z ^ (z >> 13), 0xc2b2ae35);
    return (z ^ (z >> 16)) & 0xffffffff;
  }

  for (var i = shuffled.length - 1; i > 0; i--) {
    final j = next() % (i + 1);
    final t = shuffled[i];
    shuffled[i] = shuffled[j];
    shuffled[j] = t;
  }

  final order = List<int>.generate(n, (i) => i);
  for (var k = 0; k < movable.length; k++) {
    order[movable[k]] = shuffled[k];
  }
  final answers = answerIndexes.toSet();
  final newAnswers = <int>[
    for (var i = 0; i < n; i++)
      if (answers.contains(order[i])) i,
  ];
  return ChoiceShuffleResult(
    options: [for (final o in order) options[o]],
    answerIndexes: newAnswers,
    order: order,
  );
}
