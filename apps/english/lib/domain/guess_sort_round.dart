import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

class SortBasket {
  const SortBasket({required this.id, required this.label});
  final String id;
  final String label;
}

class SortThing {
  const SortThing({
    required this.id,
    required this.word,
    required this.group,
    this.hint = '',
    this.zh = '',
  });
  final String id;
  final String word;
  final String group;
  final String hint;
  final String zh;
}

/// 一组分拣：2–3 个篮子，4–10 个物件。
class SortSet {
  const SortSet({
    required this.id,
    required this.title,
    required this.groups,
    required this.items,
  });
  final String id;
  final String title;
  final List<SortBasket> groups;
  final List<SortThing> items;
}

/// 分拣篮一局（R8）：纯 Dart。放错回弹、可重来、不扣分；
/// 同一物件连续放错 2 次降档：正确的篮子高亮提示。
/// 物件按篮子轮流排列再按 seed 旋转，同一篮子不会连续超过 3 个（不累七条）。
class GuessSortRound {
  GuessSortRound({required List<SortSet> sets, this.seed = 0})
    : sets = List.unmodifiable(sets) {
    if (sets.isEmpty) throw ArgumentError('至少一组');
    for (final s in sets) {
      if (s.groups.length < 2 || s.groups.length > 3) {
        throw ArgumentError('篮子须为 2 至 3 个：${s.id}');
      }
      if (s.items.length < 4 || s.items.length > 10) {
        throw ArgumentError('物件须为 4 至 10 个：${s.id}');
      }
      final ids = s.groups.map((g) => g.id).toSet();
      if (s.items.any((i) => !ids.contains(i.group))) {
        throw ArgumentError('物件归属未知篮子：${s.id}');
      }
    }
    _start();
  }

  static const int downgradeAfter = 2;

  final List<SortSet> sets;
  final int seed;
  final EnglishKitScorer scorer = EnglishKitScorer();

  int setIndex = 0;
  int pos = 0;
  int wrongInItem = 0;
  int totalWrong = 0;
  bool showAnswer = false;
  bool justShownAnswer = false;
  late List<SortThing> _queue;
  final List<SortThing> learned = [];
  final Set<String> _learnedKeys = {};

  SortSet get current => sets[setIndex];
  SortThing get thing => _queue[pos];
  int get total => sets.length;
  int get placed => pos;
  bool get setDone => pos >= _queue.length;
  bool get isFinished => setIndex >= sets.length - 1 && setDone;
  List<SortThing> get queue => List.unmodifiable(_queue);

  void _start() {
    final s = sets[setIndex];
    final byGroup = [
      for (final g in s.groups) [...s.items.where((i) => i.group == g.id)],
    ];
    final mixed = <SortThing>[];
    var more = true;
    for (var k = 0; more; k++) {
      more = false;
      for (final l in byGroup) {
        if (k < l.length) {
          mixed.add(l[k]);
          more = true;
        }
      }
    }
    final r = mixed.isEmpty ? 0 : seed % mixed.length;
    _queue = [...mixed.sublist(r), ...mixed.sublist(0, r)];
    pos = 0;
    wrongInItem = 0;
    showAnswer = false;
    justShownAnswer = false;
  }

  /// 把当前物件放进篮子 [groupId]。返回是否放对；放错不前进、不扣分。
  bool place(String groupId) {
    if (setDone) return false;
    justShownAnswer = false;
    final t = thing;
    final ok = t.group == groupId;
    scorer.call(kit.GameAnswer(itemId: t.id, correct: ok, durationMs: 0));
    if (ok) {
      if (_learnedKeys.add('${current.id}/${t.id}')) learned.add(t);
      pos++;
      wrongInItem = 0;
      showAnswer = false;
      return true;
    }
    wrongInItem++;
    totalWrong++;
    if (wrongInItem >= downgradeAfter && !showAnswer) {
      showAnswer = true;
      justShownAnswer = true;
    }
    return false;
  }

  void next() {
    if (!setDone || setIndex >= sets.length - 1) return;
    setIndex++;
    _start();
  }
}
