import 'dart:math';

import 'package:shared/game_kit/engines.dart' as kit;

import 'game_item.dart';
import 'game_kit_bridge.dart';

/// 下落小游戏的一局，规则由共通 game kit 的 FallingChoiceEngine 裁判（WBS 8.8，EN-T-049）。
/// 对外接口与旧的 FallingRound 一致，页面只需换类型；计分仍由英语层的 [EnglishKitScorer] 负责。
///
/// 一局的目标词是 [goal] 个互不相同的词，依次作为“当前目标”；其余词为干扰词。
/// 目标飞走时扣命，并排到队尾稍后再出现（引擎要求全部目标都被接住才算通关）。
class KitFallingRound {
  KitFallingRound({
    required List<GameItem> items,
    required int goal,
    required this.scoreForStreak,
    int lives = 3,
    int seed = 0,
  }) : assert(items.isNotEmpty),
       _random = Random(seed) {
    final shuffled = [...items]..shuffle(_random);
    // 至少留一个干扰词；词太少时缩小目标数。
    final count = min(goal, max(1, shuffled.length - 1));
    this.goal = count;
    _queue.addAll(shuffled.take(count));
    _distractors = shuffled.skip(count).toList();
    _engine = kit.FallingChoiceEngine()
      ..start(
        buildFallingConfig(
          targets: _queue.toList(),
          distractors: _distractors,
          onAnswer: _scorer.call,
          lives: lives,
        ),
      );
  }

  /// 计分规则由调用方注入，kit 本身不计分。
  final int Function(int streak) scoreForStreak;
  final Random _random;
  final List<GameItem> _queue = [];
  final EnglishKitScorer _scorer = EnglishKitScorer();
  late final List<GameItem> _distractors;
  late final kit.FallingChoiceEngine _engine;

  /// 实际目标数（词太少时可能小于传入值）。
  late final int goal;
  int points = 0;

  GameItem get target => _queue.first;
  int get score => _engine.caughtCount;
  int get lives => _engine.lives;
  int get streak => _scorer.streak;
  int get bestStreak => _scorer.bestStreak;
  bool get isOver => _engine.finished;
  bool get isWon => _engine.won;

  /// 随机取一个干扰词（不在本局目标集合里）。
  GameItem randomDistractor() => _distractors.isEmpty
      ? target
      : _distractors[_random.nextInt(_distractors.length)];

  /// 点中一个单词。返回是否点中了当前目标。
  bool hit(GameItem item) {
    if (isOver) return false;
    final kitItem = toKitItem(item);
    if (item.id == target.id) {
      final ok = _engine.catchItem(kitItem);
      if (ok) {
        _queue.removeAt(0);
        points += scoreForStreak(_scorer.streak);
      }
      return ok;
    }
    if (_queue.any((t) => t.id == item.id)) {
      // 目标集合里的非当前目标：按点错处理，不让引擎当作接住。
      _engine.miss(kitItem);
    } else {
      _engine.catchItem(kitItem);
    }
    return false;
  }

  /// 当前目标掉到底部没有被点中：扣命，目标排到队尾。
  void targetEscaped() {
    if (isOver) return;
    _engine.miss(toKitItem(target));
    if (_queue.length > 1) _queue.add(_queue.removeAt(0));
  }
}
