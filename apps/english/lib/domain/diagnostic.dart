/// 入门诊断（WBS 4.2，英语-15）。
///
/// 依据 docs/product/english-user-attraction.md §2.2、§2.3：
/// - 以「前哨战」呈现，约 2 分钟，题目难度从低到高，玩家可随时停下；
/// - 不打分、不排名，只给「起点」与「建议」；
/// - 结果决定起始册次（用题库题，题目由调用方传入）。
library;

/// 诊断时长上限（秒），约 2 分钟。
const diagnosticMaxSeconds = 120;

/// 一道诊断题：[band] 是难度档（0 最低，对应册次由调用方映射）。
class DiagnosticQuestion {
  const DiagnosticQuestion({required this.id, required this.band});

  final String id;
  final int band;
}

/// 诊断结果：只含起点与建议，不含分数。
class DiagnosticResult {
  const DiagnosticResult({
    required this.startBand,
    required this.answered,
    required this.stoppedEarly,
  });

  /// 建议起始难度档（对应册次）。
  final int startBand;
  final int answered;

  /// 玩家中途停下或超时。
  final bool stoppedEarly;
}

/// 按难度从低到高排序（同档保持原顺序），每档取 [perBand] 题。
List<DiagnosticQuestion> buildDiagnosticLadder(
  List<DiagnosticQuestion> pool, {
  int perBand = 2,
}) {
  final byBand = <int, List<DiagnosticQuestion>>{};
  for (final q in pool) {
    byBand.putIfAbsent(q.band, () => []).add(q);
  }
  final bands = byBand.keys.toList()..sort();
  return [for (final b in bands) ...byBand[b]!.take(perBand)];
}

/// 一次诊断会话：从最低档起逐题作答；某档答对不足一半即不再往上。
class DiagnosticSession {
  DiagnosticSession(this.ladder);

  final List<DiagnosticQuestion> ladder;

  int _index = 0;
  int _elapsed = 0;
  bool _stopped = false;
  bool _blocked = false;
  final Map<int, int> _correct = {};
  final Map<int, int> _seen = {};

  /// 当前题；结束后为 null。
  DiagnosticQuestion? get current => finished ? null : ladder[_index];

  bool get finished =>
      _stopped ||
      _blocked ||
      _index >= ladder.length ||
      _elapsed >= diagnosticMaxSeconds;

  /// 作答一题，[seconds] 为用时。
  void answer({required bool correct, required int seconds}) {
    final q = current;
    if (q == null) return;
    _elapsed += seconds < 0 ? 0 : seconds;
    _seen[q.band] = (_seen[q.band] ?? 0) + 1;
    if (correct) _correct[q.band] = (_correct[q.band] ?? 0) + 1;
    _index++;
    final bandDone = _index >= ladder.length || ladder[_index].band != q.band;
    if (bandDone && (_correct[q.band] ?? 0) * 2 < (_seen[q.band] ?? 0)) {
      _blocked = true;
    }
  }

  /// 玩家随时停下。
  void stop() => _stopped = true;

  /// 结果：起点为连续答对过半且答完整档的最高档；一档都没过则从最低档开始。
  DiagnosticResult result() {
    var start = ladder.isEmpty ? 0 : ladder.first.band;
    final answered = _seen.values.fold(0, (a, b) => a + b);
    final bands = _seen.keys.toList()..sort();
    for (final b in bands) {
      final complete = _seen[b]! >= _bandSize(b);
      if (complete && (_correct[b] ?? 0) * 2 >= _seen[b]!) {
        start = b;
      } else {
        break;
      }
    }
    return DiagnosticResult(
      startBand: start,
      answered: answered,
      stoppedEarly: _stopped || _elapsed >= diagnosticMaxSeconds,
    );
  }

  int _bandSize(int band) => ladder.where((q) => q.band == band).length;
}
