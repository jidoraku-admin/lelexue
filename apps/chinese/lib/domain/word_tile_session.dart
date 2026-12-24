// CH-86 要求页 02：词卡拖拼会话（纯 Dart）。
// 换词不限次不扣分；确认才判对错；连错 2 次只留两个候选并提示；无计时。

import 'package:shared/game_kit/game_kit.dart';

import 'word_tile_data.dart';

enum WordTileOutcome { correct, wrong }

class WordTileSession {
  WordTileSession(this.items, this.onAnswer, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    if (items.isEmpty) throw ArgumentError('至少一句');
    _since = _clock();
    _reset();
  }

  final List<WordTileItem> items;
  final AnswerReporter onAnswer;
  final DateTime Function() _clock;
  late DateTime _since;
  int _index = 0;
  int _wrong = 0;
  int _usedRight = 0;
  int _firstTry = 0;
  late List<String?> _slots;

  int get total => items.length;
  int get step => _index;
  bool get isDone => _index >= items.length;
  WordTileItem? get current => isDone ? null : items[_index];

  /// 本题已连续确认错的次数。
  int get wrongCount => _wrong;

  /// 到目前为止一次就用对的词数（完成时说「你用对了N个词」）。
  int get usedRight => _usedRight;

  /// 一次就答对的题数（结算页星级用）。
  int get firstTryCorrect => _firstTry;

  List<String?> get slots => List.unmodifiable(_slots);
  bool get allFilled => _slots.every((s) => s != null);

  void _reset() {
    _slots = List<String?>.filled(current?.blanks ?? 0, null);
  }

  /// 当前显示的候选词：连错 2 次后只留答案和一个干扰词。
  List<String> get visibleCandidates {
    final c = current!;
    if (_wrong < 2) return c.candidates;
    final distractor = c.candidates.firstWhere((w) => !c.answers.contains(w));
    return [
      for (final w in c.candidates)
        if (c.answers.contains(w) || w == distractor) w,
    ];
  }

  /// 已放进空位的词不再出现在词卡托盘里。
  List<String> get tray => [
    for (final w in visibleCandidates)
      if (!_slots.contains(w)) w,
  ];

  /// 把词放入空位；词若在别的空位，先从那里拿出；原来占着该空的词退回托盘。
  void place(int slotIndex, String word) {
    final c = current;
    if (c == null) throw StateError('已全部完成');
    if (slotIndex < 0 || slotIndex >= _slots.length) {
      throw RangeError.index(slotIndex, _slots, 'slotIndex');
    }
    if (!c.candidates.contains(word)) throw ArgumentError('不是候选词：$word');
    final from = _slots.indexOf(word);
    if (from >= 0) _slots[from] = null;
    _slots[slotIndex] = word;
  }

  void remove(int slotIndex) {
    if (slotIndex < 0 || slotIndex >= _slots.length) {
      throw RangeError.index(slotIndex, _slots, 'slotIndex');
    }
    _slots[slotIndex] = null;
  }

  /// 当前句子：空里放了词就换成词，没放保留 `___`。
  String get currentSentence {
    final c = current;
    if (c == null) return '';
    var i = 0;
    return c.sentence.replaceAllMapped(
      wordTileBlank,
      (_) => _slots[i++] ?? wordTileBlank,
    );
  }

  /// 词放进去后的句意提示（数据没给则 null）。
  String? hintFor(String word) => current?.hints[word];

  /// 确认当前句。有空没填抛 [StateError]。
  WordTileOutcome confirm() {
    final c = current;
    if (c == null) throw StateError('已全部完成');
    if (!allFilled) throw StateError('还有空没填');
    var ok = true;
    for (var i = 0; i < c.blanks; i++) {
      if (_slots[i] != c.answers[i]) ok = false;
    }
    final now = _clock();
    onAnswer(
      GameAnswer(
        itemId: c.id,
        correct: ok,
        durationMs: now.difference(_since).inMilliseconds,
      ),
    );
    _since = now;
    if (!ok) {
      _wrong++;
      _slots = List<String?>.filled(c.blanks, null);
      return WordTileOutcome.wrong;
    }
    if (_wrong == 0) {
      _usedRight += c.blanks;
      _firstTry++;
    }
    _wrong = 0;
    _index++;
    _reset();
    return WordTileOutcome.correct;
  }
}
