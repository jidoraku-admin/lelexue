import 'dart:math';

import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 一道找拼写错题：一个词被换掉一个字母，点出错的那个字母位置。
class SpellSpotItem {
  SpellSpotItem({
    required this.id,
    required this.word,
    required this.shown,
    this.zh = '',
  }) : wrongIndex = _diff(word, shown);

  /// 中文释义（EN-T-479：题干图下面写出来，帮孩子认词）。
  final String zh;

  final String id;

  /// 正确拼写。
  final String word;

  /// 展示的错误拼写（与 [word] 等长、恰有一个字母不同）。
  final String shown;

  /// 错字母的位置。
  final int wrongIndex;

  /// 改正时三选一的字母（EN-T-646）：正确字母、错写的字母、再加一个同类字母；顺序按词固定。
  List<String> get options {
    final right = word[wrongIndex], bad = shown[wrongIndex];
    const vowels = 'aeiou', consonants = 'bcdfghjklmnpqrstvwxyz';
    final pool = vowels.contains(right) ? vowels : consonants;
    var k = word.codeUnits.fold<int>(0, (a, b) => a + b) % pool.length;
    while (pool[k] == right || pool[k] == bad) {
      k = (k + 1) % pool.length;
    }
    final list = [right, bad, pool[k]];
    final shift = word.length % 3;
    return [...list.skip(shift), ...list.take(shift)];
  }

  static int _diff(String a, String b) {
    if (a.length != b.length) throw ArgumentError('长度需相同');
    final idx = <int>[];
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) idx.add(i);
    }
    if (idx.length != 1) throw ArgumentError('必须恰有一个字母不同');
    return idx.single;
  }
}

enum SpotMove { right, wrong, ignored }

/// 找拼写错一局（EN-T-394 ④）：纯 Dart。
/// 点对错字母即改正并前进；点错只提示，不扣分、不限时、不会输。默认 5 题。
class SpellSpotRound {
  SpellSpotRound({
    required List<SpellSpotItem> items,
    int questions = 5,
    int seed = 0,
  }) {
    if (items.isEmpty || questions < 1) throw ArgumentError('参数不合法');
    if (items.map((e) => e.id).toSet().length != items.length) {
      throw ArgumentError('题目 id 重复');
    }
    final list = [...items]..shuffle(Random(seed));
    queue = List.unmodifiable(list.take(min(questions, list.length)));
  }

  late final List<SpellSpotItem> queue;
  final List<String> learned = [];
  final EnglishKitScorer scorer = EnglishKitScorer();
  int misses = 0;
  int _pos = 0;

  int get total => queue.length;
  int get done => _pos;
  bool get isFinished => _pos >= queue.length;
  SpellSpotItem? get current => isFinished ? null : queue[_pos];

  /// 提示：错字母位置。
  int? get hint => current?.wrongIndex;

  SpotMove tap(int index) {
    final it = current;
    if (it == null || index < 0 || index >= it.shown.length) {
      return SpotMove.ignored;
    }
    if (index != it.wrongIndex) {
      misses++;
      return SpotMove.wrong;
    }
    learned.add(it.word);
    scorer.call(kit.GameAnswer(itemId: it.id, correct: true, durationMs: 0));
    _pos++;
    return SpotMove.right;
  }
}
