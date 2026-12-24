import 'dart:math';

import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 锅里的一种食材（Unit 6 Food）。
class FoodItem {
  const FoodItem({
    required this.id,
    required this.label,
    this.img = '',
    this.audioId = '',
  });

  final String id;
  final String label;
  final String img;
  final String audioId;
}

/// 捞的结果：捞对、捞错放回、已捞走或已结束则忽略。
enum FishMove { caught, released, ignored }

/// 捞食材一局（EN-T-394 ③）：纯 Dart。
/// 锅里浮着若干食材，先听到一个食物词，捞出对应的那一个；
/// 捞错只放回锅里并提示，不扣分、不限时、不会输。默认 5 题（食材不足则按食材数）。
class FishFoodRound {
  FishFoodRound({
    required List<FoodItem> items,
    int questions = 5,
    int seed = 0,
  }) {
    if (items.length < 2 || questions < 1) throw ArgumentError('参数不合法');
    if (items.map((e) => e.id).toSet().length != items.length) {
      throw ArgumentError('食材 id 重复');
    }
    final rng = Random(seed);
    pot = List.unmodifiable([...items]..shuffle(rng));
    final order = [for (var i = 0; i < pot.length; i++) i]..shuffle(rng);
    queue = List.unmodifiable(order.take(min(questions, pot.length)));
  }

  /// 锅里的全部食材（已打乱）。
  late final List<FoodItem> pot;

  /// 要听的词在 [pot] 里的下标，按顺序。
  late final List<int> queue;

  final Set<int> caughtSet = {};
  final List<String> learned = [];
  final EnglishKitScorer scorer = EnglishKitScorer();
  int releases = 0;
  int _pos = 0;

  int get total => queue.length;
  int get caught => caughtSet.length;
  bool get isFinished => _pos >= queue.length;

  /// 现在要听的词对应的食材下标；结束为 null。
  int? get target => isFinished ? null : queue[_pos];

  /// 提示：目标食材。
  int? get hint => target;

  /// 捞食材 [i]。
  FishMove fish(int i) {
    if (isFinished || i < 0 || i >= pot.length || caughtSet.contains(i)) {
      return FishMove.ignored;
    }
    if (i != target) {
      releases++;
      return FishMove.released;
    }
    caughtSet.add(i);
    final it = pot[i];
    learned.add(it.label);
    scorer.call(kit.GameAnswer(itemId: it.id, correct: true, durationMs: 0));
    _pos++;
    return FishMove.caught;
  }
}
