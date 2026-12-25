// CH-138 第一阶段：碎片拼词会话（纯 Dart）。
// 上方列出本单元课本里的目标词，下面散着单字碎片；依次点碎片拼出一个词，
// 拼对就划掉该词，拼不成就退回碎片。无计时、不扣分。

import 'package:shared/game_kit/game_kit.dart';

import 'word_chain_session.dart';

/// 从接龙题取本单元课本里的词（起始词＋能接上的词），去重，只留 2–4 个字。
List<String> fragmentWordsFromRounds(List<WordChainRound> rounds) {
  final seen = <String>{};
  for (final r in rounds) {
    for (final w in [
      r.start.word,
      for (final c in r.hand)
        if (c.key == r.start.key) c.word,
    ]) {
      final n = w.runes.length;
      if (n >= 2 && n <= 4) seen.add(w);
    }
  }
  return seen.toList();
}

/// 词 → 课本解析：取第一条提到「词」的题目解析，结算页点词时展示。
Map<String, String> explanationsFromRounds(List<WordChainRound> rounds) {
  final m = <String, String>{};
  for (final w in fragmentWordsFromRounds(rounds)) {
    for (final r in rounds) {
      if (r.explanation.contains('「$w」')) {
        m[w] = r.explanation;
        break;
      }
    }
  }
  return m;
}

/// 一局取 [count] 个词：按轮次轮转，再玩一次换一组。
List<String> pickFragmentWords(List<String> all, int round, {int count = 5}) {
  if (all.length <= count) {
    // 词不多时也尽量去掉与前面重复字的词（只少一个词、至少留 3 个），碎片里不出现两个一样的字。
    final kept = _noSharedChars(all, all.length);
    return kept.length >= 3 && kept.length >= all.length - 1
        ? kept
        : List.of(all);
  }
  final start = (round * count) % all.length;
  final rotated = [
    for (var i = 0; i < all.length; i++) all[(start + i) % all.length],
  ];
  // 先挑互相没有重复字的词，碎片里不出现两个一模一样的字，免得分不清；不够再按顺序补。
  final out = _noSharedChars(rotated, count);
  for (final w in rotated) {
    if (out.length >= count) break;
    if (!out.contains(w)) out.add(w);
  }
  return out;
}

/// 依次挑词，跳过与已挑的词有相同字的词，最多 [count] 个。
List<String> _noSharedChars(List<String> words, int count) {
  final out = <String>[];
  final chars = <int>{};
  for (final w in words) {
    if (out.length >= count) break;
    if (w.runes.every((r) => !chars.contains(r))) {
      out.add(w);
      chars.addAll(w.runes);
    }
  }
  return out;
}

enum FragmentOutcome { picked, struck, bounced, ignored }

class FragmentWordSession {
  FragmentWordSession(this.targets, this.onAnswer, {List<int>? order})
    : fragments = [
        for (final w in targets) ...w.runes.map(String.fromCharCode),
      ] {
    if (targets.isEmpty) throw ArgumentError('至少一个词');
    final o =
        order ?? (List<int>.generate(fragments.length, (i) => i)..shuffle());
    if (o.length != fragments.length || o.toSet().length != o.length) {
      throw ArgumentError('order 必须是碎片下标的一个排列');
    }
    shownOrder = o;
  }

  final List<String> targets;
  final AnswerReporter onAnswer;

  /// 全部碎片（按目标词顺序拼接，展示顺序见 [shownOrder]）。
  final List<String> fragments;
  late final List<int> shownOrder;

  final List<int> _picked = [];
  final Set<String> _struck = {};
  final Set<int> _used = {};

  List<int> get picked => List.unmodifiable(_picked);
  String get pickedText => _picked.map((i) => fragments[i]).join();
  bool isStruck(String word) => _struck.contains(word);
  bool isUsed(int fragmentIndex) => _used.contains(fragmentIndex);
  bool get isDone => _struck.length == targets.length;
  int get struckCount => _struck.length;

  /// 拼不成退回碎片的次数（结算页算「一次拼对」用）。
  int get bounceCount => _bounces;
  int _bounces = 0;

  /// 点第 [i] 个碎片。已用掉或已选中的碎片不再响应。
  FragmentOutcome tap(int i) {
    if (i < 0 || i >= fragments.length) {
      throw RangeError.index(i, fragments, 'i');
    }
    if (isDone || _used.contains(i) || _picked.contains(i)) {
      return FragmentOutcome.ignored;
    }
    _picked.add(i);
    final text = pickedText;
    final left = [
      for (final w in targets)
        if (!_struck.contains(w)) w,
    ];
    if (left.contains(text)) {
      _struck.add(text);
      _used.addAll(_picked);
      _picked.clear();
      onAnswer(GameAnswer(itemId: 'frag:$text', correct: true, durationMs: 0));
      return FragmentOutcome.struck;
    }
    final longest = left
        .map((w) => w.runes.length)
        .reduce((a, b) => a > b ? a : b);
    if (_picked.length >= longest) {
      onAnswer(GameAnswer(itemId: 'frag:$text', correct: false, durationMs: 0));
      _picked.clear();
      _bounces++;
      return FragmentOutcome.bounced;
    }
    return FragmentOutcome.picked;
  }

  /// 撤回最后点的一个碎片。
  void undo() {
    if (_picked.isNotEmpty) _picked.removeLast();
  }
}
