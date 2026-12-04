/// 首批四个玩法的无界面规则引擎（S-09-c）。
///
/// 只做规则：洗牌、判定、生命、候选收窄；只上报 [GameAnswer]，不计分，
/// 不认识学科。界面层调用这些引擎的方法并渲染状态。
library game_kit_engines;

import 'dart:math';

import 'game_kit.dart';

/// 毫秒时钟，测试时可注入。
typedef NowMs = int Function();

int _systemNowMs() => DateTime.now().millisecondsSinceEpoch;

/// 引擎公共部分：持有配置、计时并上报。
abstract class _BaseEngine<C extends GameMechanicConfig> implements GameMechanic {
  _BaseEngine({NowMs? nowMs}) : _nowMs = nowMs ?? _systemNowMs;

  final NowMs _nowMs;
  C? _config;
  int _lastMark = 0;

  C get config {
    final c = _config;
    if (c == null) throw StateError('玩法尚未 start');
    return c;
  }

  bool get started => _config != null;

  void onStart(C config);

  @override
  void start(GameMechanicConfig config) {
    if (config is! C) {
      throw ArgumentError('配置类型不匹配：${config.runtimeType}');
    }
    _config = config;
    _lastMark = _nowMs();
    onStart(config);
  }

  void report(String itemId, bool correct) {
    final now = _nowMs();
    config.onAnswer(GameAnswer(
      itemId: itemId,
      correct: correct,
      durationMs: now - _lastMark,
    ));
    _lastMark = now;
  }

  @override
  void dispose() {
    _config = null;
  }
}

/// 一张配对牌。同一对的两张牌 [pairId] 相同。
class MatchCard {
  const MatchCard(this.pairId, this.item);
  final String pairId;
  final GameItem item;
}

/// 配对引擎：洗牌、两张一组判定、连对计数。
class MatchEngine extends _BaseEngine<MatchConfig> {
  MatchEngine({Random? random, super.nowMs}) : _random = random ?? Random();

  final Random _random;
  List<MatchCard> _cards = [];
  final Set<int> _matched = {};
  int? _selected;
  int _streak = 0;
  int _bestStreak = 0;

  List<MatchCard> get cards => List.unmodifiable(_cards);
  bool isMatched(int index) => _matched.contains(index);
  int? get selectedIndex => _selected;
  int get streak => _streak;
  int get bestStreak => _bestStreak;
  bool get finished => _cards.isNotEmpty && _matched.length == _cards.length;

  @override
  void onStart(MatchConfig config) {
    _cards = [
      for (final p in config.pairs) ...[
        MatchCard(p.$1.id, p.$1),
        MatchCard(p.$2.id, p.$2),
      ],
    ]..shuffle(_random);
    _matched.clear();
    _selected = null;
    _streak = 0;
    _bestStreak = 0;
  }

  /// 点选一张牌。选第二张时判定并上报，返回是否配对成功；
  /// 只是选中第一张、取消选择或点了已配对的牌时返回 null。
  bool? select(int index) {
    if (!started) throw StateError('玩法尚未 start');
    if (index < 0 || index >= _cards.length) {
      throw RangeError.index(index, _cards, 'index');
    }
    if (_matched.contains(index) || finished) return null;
    final first = _selected;
    if (first == null) {
      _selected = index;
      return null;
    }
    if (first == index) {
      _selected = null; // 再点一次取消选择
      return null;
    }
    _selected = null;
    final a = _cards[first];
    final b = _cards[index];
    final ok = a.pairId == b.pairId;
    if (ok) {
      _matched.add(first);
      _matched.add(index);
      _streak++;
      if (_streak > _bestStreak) _bestStreak = _streak;
    } else {
      _streak = 0;
    }
    report(a.pairId, ok);
    return ok;
  }
}

/// 下落选择引擎：命中、误接、漏接与生命。
/// 下落动画与时序由界面层驱动，引擎只回答"这次点击或漏接算什么"。
class FallingChoiceEngine extends _BaseEngine<FallingChoiceConfig> {
  FallingChoiceEngine({super.nowMs});

  int _lives = 0;
  final Set<String> _caught = {};

  int get lives => _lives;
  int get caughtCount => _caught.length;
  bool get won => started && _caught.length == config.targets.length;
  bool get lost => started && _lives <= 0;
  bool get finished => won || lost;

  @override
  void onStart(FallingChoiceConfig config) {
    _lives = config.lives;
    _caught.clear();
  }

  bool _isTarget(GameItem item) => config.targets.any((t) => t.id == item.id);

  /// 玩家接住（点击）一个下落条目。
  /// 目标且未接过：命中；干扰项或重复目标：误接，扣一条生命。
  bool catchItem(GameItem item) {
    if (finished) return false;
    final ok = _isTarget(item) && !_caught.contains(item.id);
    if (ok) {
      _caught.add(item.id);
    } else {
      _lives--;
    }
    report(item.id, ok);
    return ok;
  }

  /// 目标条目落地未接住：漏接，扣一条生命。干扰项落地不算漏接。
  void miss(GameItem item) {
    if (finished) return;
    if (!_isTarget(item) || _caught.contains(item.id)) return;
    _lives--;
    report(item.id, false);
  }
}

/// 出牌引擎：按属性与顶牌匹配出牌。
class CardPlayEngine extends _BaseEngine<CardPlayConfig> {
  CardPlayEngine({super.nowMs});

  List<GameCard> _hand = [];
  GameCard? _top;

  List<GameCard> get hand => List.unmodifiable(_hand);
  GameCard get topCard => _top ?? (throw StateError('玩法尚未 start'));
  bool get finished => started && _hand.isEmpty;

  /// 手牌中是否有可出的牌。
  bool get hasPlayable => _hand.any((c) => c.attribute == topCard.attribute);

  @override
  void onStart(CardPlayConfig config) {
    _hand = List.of(config.hand);
    _top = config.startCard;
  }

  /// 出手牌中的第 [index] 张。属性与顶牌相同才成功，并成为新顶牌。
  bool play(int index) {
    if (index < 0 || index >= _hand.length) {
      throw RangeError.index(index, _hand, 'index');
    }
    final card = _hand[index];
    final ok = card.attribute == topCard.attribute;
    if (ok) {
      _hand.removeAt(index);
      _top = card;
    }
    report(card.item.id, ok);
    return ok;
  }
}

/// 猜测引擎：通过提问收窄候选，猜中或猜错结束。
class GuessEngine extends _BaseEngine<GuessConfig> {
  GuessEngine({Random? random, super.nowMs}) : _random = random ?? Random();

  final Random _random;
  GameItem? _answer;
  List<GameItem> _remaining = [];
  final Set<String> _asked = {};
  bool _finished = false;
  bool _won = false;

  GameItem get answer => _answer ?? (throw StateError('玩法尚未 start'));
  List<GameItem> get remaining => List.unmodifiable(_remaining);
  bool get finished => _finished;
  bool get won => _won;

  @override
  void onStart(GuessConfig config) {
    if (config.candidates.isEmpty) {
      throw ArgumentError('候选集不能为空');
    }
    _answer = config.candidates[_random.nextInt(config.candidates.length)];
    _remaining = List.of(config.candidates);
    _asked.clear();
    _finished = false;
    _won = false;
  }

  /// 提问。返回答案是否满足该特征，并据此收窄候选。重复提问不改变状态，也不重复上报。
  bool ask(String questionId) {
    if (_finished) throw StateError('本局已结束');
    final q = config.questions.firstWhere(
      (q) => q.id == questionId,
      orElse: () => throw ArgumentError('未知问题：$questionId'),
    );
    final yes = q.matches(answer);
    if (_asked.add(questionId)) {
      _remaining = _remaining.where((c) => q.matches(c) == yes).toList();
      report(questionId, true);
    }
    return yes;
  }

  /// 猜一个候选。猜中则获胜，猜错则本局失败。
  bool guess(String candidateId) {
    if (_finished) throw StateError('本局已结束');
    final ok = candidateId == answer.id;
    _finished = true;
    _won = ok;
    report(candidateId, ok);
    return ok;
  }
}
