import 'dart:math';

import 'package:shared/game_kit/engines.dart' as kit;

import 'game_item.dart';
import 'game_kit_bridge.dart';
import 'twenty_questions.dart';

/// 固定返回某个下标的随机数：让英语层决定答案，kit 引擎照常用它裁判。
class _FixedIndex implements Random {
  _FixedIndex(this.index);
  final int index;

  @override
  int nextInt(int max) => index % max;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}

/// 20 个问题的一局，提问与猜中由共通 game kit 的 GuessEngine 裁判（WBS 8.8，EN-T-049）。
/// 对外接口与旧的 [TwentyQuestions] 一致，页面只需换类型。
///
/// kit 的规则是“猜错即结束”；英语的规则更宽容：猜错只算一次提问并排除该词，
/// 次数用完才结束。所以猜错由英语层处理，只有猜中才交给 kit 判定获胜。
class KitGuessRound {
  KitGuessRound({
    required List<GameItem> items,
    this.maxQuestions = TwentyQuestions.defaultMax,
    int secretIndex = 0,
  }) : _items = List.of(items),
       _candidates = List.of(items) {
    _questions = TwentyQuestions(
      items: items,
      maxQuestions: maxQuestions,
    ).availableQuestions();
    _engine = kit.GuessEngine(random: _FixedIndex(secretIndex))
      ..start(
        buildGuessConfig(
          candidates: _items,
          questions: _questions,
          onAnswer: _scorer.call,
        ),
      );
  }

  static const int defaultMax = TwentyQuestions.defaultMax;

  final int maxQuestions;
  final List<GameItem> _items;
  final EnglishKitScorer _scorer = EnglishKitScorer();
  late final List<YesNoQuestion> _questions;
  late final kit.GuessEngine _engine;
  List<GameItem> _candidates;
  int asked = 0;

  int get remainingCandidates => _candidates.length;
  List<GameItem> get candidates => List.unmodifiable(_candidates);
  bool get isWon => _engine.won;
  bool get isOver => isWon || asked >= maxQuestions;

  /// 仍能把当前候选词分成两部分的问题。
  List<YesNoQuestion> availableQuestions() => _questions.where((q) {
    final yes = _candidates.where(q.test).length;
    return yes > 0 && yes < _candidates.length;
  }).toList();

  /// 提问，返回答案；候选词按答案收窄。
  bool ask(YesNoQuestion q) {
    if (isOver) throw StateError('游戏已结束');
    final index = _questions.indexOf(q);
    if (index < 0) throw ArgumentError('不是本局的问题');
    asked++;
    final yes = _engine.ask('q$index');
    _candidates = _candidates.where((w) => q.test(w) == yes).toList();
    return yes;
  }

  /// 直接猜。猜中即胜利；猜错算一次提问，并排除该词。
  bool guess(GameItem word) {
    if (isOver) throw StateError('游戏已结束');
    asked++;
    if (word.id == _engine.answer.id) {
      return _engine.guess(word.id);
    }
    _candidates = _candidates.where((c) => c.id != word.id).toList();
    return false;
  }

  bool candidatesContain(GameItem w) => _candidates.any((c) => c.id == w.id);

  /// 只在游戏结束时揭示答案。
  GameItem reveal() => _items.firstWhere((i) => i.id == _engine.answer.id);
}
