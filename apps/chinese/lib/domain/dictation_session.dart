// CH-75：语文听写纯逻辑（设计见 docs/product/chinese-dictation-and-workshop-bridge-design.md 第 1、3 节）。
// 一组至多 5 个会写字；孩子在自己纸上写、翻卡自评；选「再看看」的字在本组末尾重听一次
// （只重来一轮）。无计时、无分数、无正确率，不进 chineseLessonSteps，不改课星级。
import 'dart:math';

/// 一组听写的字数上限。
const int dictationGroupSize = 5;

/// 选字：只取会写字（writeGrid）；去重保序；单元复习传 [rng] 随机抽，课内取前 [size] 个。
List<String> pickDictationChars(
  List<String> writeGrid, {
  Random? rng,
  int size = dictationGroupSize,
}) {
  final seen = <String>{};
  final pool = [
    for (final c in writeGrid)
      if (seen.add(c)) c,
  ];
  if (rng != null) pool.shuffle(rng);
  return pool.take(size).toList();
}

/// 听音用的词：取该字的第一个含该字的组词，避免同音字歧义；没有则回退到字本身。
String dictationClue(String char, List<String> words) {
  for (final w in words) {
    if (w.contains(char)) return w;
  }
  return char;
}

/// 一组听写的会话状态。
class DictationSession {
  DictationSession(List<String> chars)
    : _queue = List.of(chars.take(dictationGroupSize));

  final List<String> _queue;
  final Set<String> _replayed = {};
  final Set<String> _lookAgain = {};
  int _index = 0;

  /// 本组字数（重听不增加）。
  int get total => _queue.length - _replayed.length;

  /// 当前是第几个（从 0 起，含末尾重听）。
  int get index => _index;
  bool get isFinished => _index >= _queue.length;
  String? get current => isFinished ? null : _queue[_index];

  /// 本次选过「再看看」的字（供错字复习存一个布尔标记）。
  Set<String> get lookAgainChars => Set.unmodifiable(_lookAgain);

  /// 孩子对照后自评：[correct] 为「写对了」，否则「再看看」。
  /// 「再看看」的字放到末尾再听一次；已重听过的字不再追加。
  void answer({required bool correct}) {
    final c = current;
    if (c == null) return;
    if (!correct) {
      _lookAgain.add(c);
      if (_replayed.add(c)) _queue.add(c);
    }
    _index++;
  }
}
