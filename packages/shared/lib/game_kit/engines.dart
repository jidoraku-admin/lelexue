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

/// 拖拽搭建引擎（S-20）：放置与吸附、点选放置、撤回与清空、
/// 逐槽判定（solution / judge）、放置顺序、关键槽位上报、锁定、提示。
/// 不计分，不读部件含义。
class DragBuildEngine extends _BaseEngine<DragBuildConfig> {
  DragBuildEngine({super.nowMs});

  Placements _placements = {};
  List<String> _placeOrder = [];
  final List<(Placements, List<String>)> _history = [];
  final Set<String> _locked = {};
  List<String> _tray = [];
  String? _selectedPart;
  int _attempt = 0;
  int _failedStreak = 0;
  bool _completed = false;

  Placements get placements => Map.unmodifiable(_placements);

  /// 部件托盘的初始排列（部件 id）。
  List<String> get tray => List.unmodifiable(_tray);
  String? get selectedPart => _selectedPart;
  int get attempt => _attempt;
  bool get completed => _completed;
  bool isLocked(String slotId) => _locked.contains(slotId);
  bool get canUndo => _history.isNotEmpty;

  /// 连续 3 次判定未全对后（且学科未关闭）才可展示提示。
  bool get hintsAvailable =>
      config.allowHints && !_completed && _failedStreak >= 3;

  String? hintFor(String partId) {
    if (!hintsAvailable) return null;
    return config.parts.firstWhere((p) => p.id == partId).hint;
  }

  DragSlot _slot(String id) => config.slots.firstWhere((s) => s.id == id);
  DragPart _part(String id) => config.parts.firstWhere((p) => p.id == id);

  @override
  void onStart(DragBuildConfig c) {
    _validate(c);
    final solParts = c.solution?.values.toList();
    final rnd = Random(c.shuffleSeed);
    final ids = [for (final p in c.parts) p.id];
    bool bad(List<String> t) =>
        solParts != null &&
        t.length >= solParts.length &&
        _sameList(t.sublist(0, solParts.length), solParts);
    List<String>? tray;
    for (var i = 0; i < 200 && tray == null; i++) {
      final cand = [...ids]..shuffle(rnd);
      if (!bad(cand)) tray = cand;
    }
    _tray = tray ?? ids.reversed.toList();
    _placements = {};
    _placeOrder = [];
    _history.clear();
    _locked.clear();
    _selectedPart = null;
    _attempt = 0;
    _failedStreak = 0;
    _completed = false;
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static void _validate(DragBuildConfig c) {
    final slotIds = [for (final s in c.slots) s.id];
    final partIds = [for (final p in c.parts) p.id];
    if (slotIds.isEmpty || slotIds.length > 12) {
      throw ArgumentError('槽位须为 1 至 12 个');
    }
    if (slotIds.toSet().length != slotIds.length ||
        partIds.toSet().length != partIds.length) {
      throw ArgumentError('槽位或部件 id 重复');
    }
    if (partIds.length < slotIds.length) {
      throw ArgumentError('部件数不得少于槽位数');
    }
    if (c.solution == null && c.judge == null) {
      throw ArgumentError('solution 与 judge 至少给一个');
    }
    for (final s in c.slots) {
      if (c.layout == BuildLayout.grid) {
        if (s.row == null || s.col == null) {
          throw ArgumentError('grid 布局的槽位须给 row、col');
        }
      } else if (s.x == null || s.y == null) {
        throw ArgumentError('free 布局的槽位须给 x、y');
      }
    }
    final sol = c.solution;
    if (sol != null) {
      final used = <String>{};
      sol.forEach((slotId, partId) {
        if (!slotIds.contains(slotId) || !partIds.contains(partId)) {
          throw ArgumentError('solution 引用了不存在的槽位或部件');
        }
        final slot = c.slots.firstWhere((s) => s.id == slotId);
        final part = c.parts.firstWhere((p) => p.id == partId);
        if (!slot.acceptsKind.contains(part.kind)) {
          throw ArgumentError('solution 中部件 kind 与槽位不兼容');
        }
        if (!used.add(partId) && !part.reusable) {
          throw ArgumentError('solution 重复使用了不可复用的部件');
        }
      });
    }
    if (!slotIds.toSet().containsAll(c.critical)) {
      throw ArgumentError('critical 含未知槽位 id');
    }
  }

  void _push() => _history.add(({..._placements}, [..._placeOrder]));

  /// 拖放：把部件放入槽位。kind 不兼容或槽位已锁定时弹回，返回 false，
  /// 不计错误。不可复用部件已在别处时视为移动。
  bool place(String slotId, String partId) {
    if (_completed) return false;
    if (!config.slots.any((s) => s.id == slotId) ||
        !config.parts.any((p) => p.id == partId)) {
      return false;
    }
    if (_locked.contains(slotId)) return false;
    if (!_slot(slotId).acceptsKind.contains(_part(partId).kind)) return false;
    final from = _part(partId).reusable
        ? <String>[]
        : [
            for (final e in _placements.entries)
              if (e.value == partId && e.key != slotId) e.key,
          ];
    if (from.any(_locked.contains)) return false;
    _push();
    for (final f in from) {
      _placements.remove(f);
      _placeOrder.remove(f);
    }
    _placements[slotId] = partId;
    _placeOrder.remove(slotId);
    _placeOrder.add(slotId);
    _selectedPart = null;
    if (config.checkMode == CheckMode.onPlace) _judge();
    return true;
  }

  /// 点选放置第一步：选中部件；再点同一个取消。
  void selectPart(String? partId) {
    if (_completed) return;
    _selectedPart = (partId == _selectedPart) ? null : partId;
  }

  /// 点选放置第二步：把选中的部件放到槽位。结果与拖动一致。
  bool tapSlot(String slotId) {
    final p = _selectedPart;
    if (p == null) return false;
    final ok = place(slotId, p);
    if (!ok) _selectedPart = null;
    return ok;
  }

  /// 取下槽位里的部件（回托盘）。
  bool remove(String slotId) {
    if (_completed || !_placements.containsKey(slotId)) return false;
    if (_locked.contains(slotId)) return false;
    _push();
    _placements.remove(slotId);
    _placeOrder.remove(slotId);
    return true;
  }

  /// 撤回上一步，不计错误。
  bool undo() {
    if (_completed || _history.isEmpty) return false;
    final (p, o) = _history.removeLast();
    _placements = p;
    _placeOrder = o;
    return true;
  }

  /// 清空重来（保留已锁定槽位），不计错误。
  void clear() {
    if (_completed) return;
    _push();
    _placements.removeWhere((k, _) => !_locked.contains(k));
    _placeOrder.removeWhere((k) => !_locked.contains(k));
    _selectedPart = null;
  }

  /// 检查：判定并上报。
  BuildResult submit() {
    if (_completed) throw StateError('已完成');
    return _judge();
  }

  BuildResult _judge() {
    final c = config;
    Map<String, bool>? per;
    bool done;
    final judge = c.judge;
    if (judge != null) {
      final r = judge(Map.unmodifiable(_placements));
      per = r.perSlot == null ? null : Map.of(r.perSlot!);
      done = r.correct;
    } else {
      final sol = c.solution!;
      final order = sol.keys.toList();
      per = {};
      for (final s in c.slots) {
        var ok = sol.containsKey(s.id)
            ? sol[s.id] == _placements[s.id]
            : !_placements.containsKey(s.id);
        if (ok && c.ordered && sol.containsKey(s.id)) {
          ok = _placeOrder.indexOf(s.id) == order.indexOf(s.id);
        }
        per[s.id] = ok;
      }
      done = per.values.every((v) => v);
    }
    _attempt++;
    _failedStreak = done ? 0 : _failedStreak + 1;
    _completed = done;
    if (c.lockCorrect && !done && per != null) {
      final before = _locked.length;
      per.forEach((id, ok) {
        if (ok && _placements.containsKey(id)) _locked.add(id);
      });
      // 锁定后的撤回只回到锁定之后的状态；否则撤回会把已锁定的格子清空，
      // 锁定格又不能再放，留下「放不进去」的空格（EN-T-515）。
      if (_locked.length != before) _history.clear();
    }
    final result = BuildResult(
      attempt: _attempt,
      perSlot: per == null ? null : Map.unmodifiable(per),
      wrongCritical: per == null
          ? const []
          : [
              for (final id in c.critical)
                if (per[id] == false) id,
            ],
      completed: done,
    );
    report(c.id, done);
    c.onResult?.call(result);
    return result;
  }
}

/// 排序引擎（S-21）：确定性乱序、拖动与点选换位、线性与循环判定、
/// 可互换组、关键项上报、锁定在位项、提示。不计分，不读条目含义。
class SortEngine extends _BaseEngine<SortConfig> {
  SortEngine({super.nowMs});

  List<String> _order = [];
  List<String> _initial = [];
  final Set<String> _locked = {};
  int _attempt = 0;
  int _failedStreak = 0;
  bool _completed = false;

  /// 当前顺序（条目 id）。
  List<String> get order => List.unmodifiable(_order);
  int get attempt => _attempt;
  bool get completed => _completed;
  bool isLocked(String id) => _locked.contains(id);

  /// 连续 3 次提交未全对后（且学科未关闭）才可展示提示。
  bool get hintsAvailable =>
      config.allowHints && !_completed && _failedStreak >= 3;

  /// 提示文案；未到展示条件时返回 null。
  String? hintFor(String id) {
    if (!hintsAvailable) return null;
    return config.items.firstWhere((e) => e.id == id).hint;
  }

  @override
  void onStart(SortConfig c) {
    _validate(c);
    final rnd = Random(c.shuffleSeed);
    List<String>? start;
    for (var i = 0; i < 200 && start == null; i++) {
      final cand = [for (final e in c.items) e.id]..shuffle(rnd);
      if (!_solved(c, cand)) start = cand;
    }
    if (start == null) {
      // 极端情形：用确定性的反序与旋转兜底。
      final base = c.expectedOrder.reversed.toList();
      for (var r = 0; r < base.length && start == null; r++) {
        final cand = [...base.sublist(r), ...base.sublist(0, r)];
        if (!_solved(c, cand)) start = cand;
      }
    }
    if (start == null) {
      throw ArgumentError('配置下不存在非正确的初始顺序');
    }
    _initial = start;
    _order = [...start];
    _locked.clear();
    _attempt = 0;
    _failedStreak = 0;
    _completed = false;
  }

  static void _validate(SortConfig c) {
    final ids = [for (final e in c.items) e.id];
    if (ids.length < 3 || ids.length > 8) {
      throw ArgumentError('排序条目须为 3 至 8 项');
    }
    if (ids.toSet().length != ids.length ||
        c.expectedOrder.toSet().length != c.expectedOrder.length ||
        ids.length != c.expectedOrder.length ||
        !ids.toSet().containsAll(c.expectedOrder)) {
      throw ArgumentError('items 与 expectedOrder 的 id 须一致且不重复');
    }
    if (!ids.toSet().containsAll(c.critical)) {
      throw ArgumentError('critical 含未知 id');
    }
    final seen = <String>{};
    for (final g in c.groups) {
      if (g.length < 2 || !ids.toSet().containsAll(g)) {
        throw ArgumentError('groups 含未知 id 或不足两项');
      }
      for (final id in g) {
        if (!seen.add(id)) throw ArgumentError('groups 互相重叠');
      }
      final pos = [for (final id in g) c.expectedOrder.indexOf(id)]..sort();
      if (pos.last - pos.first != g.length - 1) {
        throw ArgumentError('groups 内条目在 expectedOrder 中须连续');
      }
    }
  }

  /// 逐项在位判定。cyclic 忽略 groups。
  static Map<String, bool> _inPlace(SortConfig c, List<String> order) {
    final n = order.length;
    if (c.mode == SortMode.cyclic) {
      var best = -1;
      var bestRot = 0;
      for (var r = 0; r < n; r++) {
        var m = 0;
        for (var i = 0; i < n; i++) {
          if (order[i] == c.expectedOrder[(i + r) % n]) m++;
        }
        if (m > best) {
          best = m;
          bestRot = r;
        }
      }
      return {
        for (var i = 0; i < n; i++)
          order[i]: order[i] == c.expectedOrder[(i + bestRot) % n],
      };
    }
    final segment = <String, (int, int)>{};
    for (final g in c.groups) {
      final pos = [for (final id in g) c.expectedOrder.indexOf(id)]..sort();
      for (final id in g) {
        segment[id] = (pos.first, pos.last);
      }
    }
    return {
      for (var i = 0; i < n; i++)
        order[i]: segment.containsKey(order[i])
            ? i >= segment[order[i]]!.$1 && i <= segment[order[i]]!.$2
            : order[i] == c.expectedOrder[i],
    };
  }

  static bool _solved(SortConfig c, List<String> order) =>
      _inPlace(c, order).values.every((v) => v);

  bool _valid(int i) => i >= 0 && i < _order.length;

  /// 拖动换位：把 [from] 位置的条目移到 [to]，其间条目顺延。
  /// 涉及锁定位置时返回 false；锁定项原位不动。
  bool move(int from, int to) {
    if (_completed || !_valid(from) || !_valid(to)) return false;
    if (from == to) return true;
    if (_locked.contains(_order[from]) || _locked.contains(_order[to])) {
      return false;
    }
    final free = [
      for (var i = 0; i < _order.length; i++)
        if (!_locked.contains(_order[i])) i,
    ];
    final items = [for (final i in free) _order[i]];
    final item = items.removeAt(free.indexOf(from));
    items.insert(free.indexOf(to), item);
    for (var k = 0; k < free.length; k++) {
      _order[free[k]] = items[k];
    }
    return true;
  }

  /// 点选换位：两项互换。涉及锁定位置时返回 false。
  bool swap(int a, int b) {
    if (_completed || !_valid(a) || !_valid(b)) return false;
    if (_locked.contains(_order[a]) || _locked.contains(_order[b])) {
      return false;
    }
    final t = _order[a];
    _order[a] = _order[b];
    _order[b] = t;
    return true;
  }

  /// 回到初始乱序，解除锁定，不计错误。
  void reset() {
    if (_completed) return;
    _order = [..._initial];
    _locked.clear();
  }

  /// 检查：判定，上报 [GameAnswer] 与 [SortResult]。
  SortResult submit() {
    if (_completed) throw StateError('已完成');
    final c = config;
    final place = _inPlace(c, _order);
    final done = place.values.every((v) => v);
    _attempt++;
    _failedStreak = done ? 0 : _failedStreak + 1;
    _completed = done;
    if (c.lockCorrect && !done) {
      place.forEach((id, ok) {
        if (ok) _locked.add(id);
      });
    }
    final result = SortResult(
      attempt: _attempt,
      inPlace: Map.unmodifiable(place),
      misplacedCritical: [
        for (final id in c.critical)
          if (place[id] == false) id,
      ],
      completed: done,
    );
    report(c.id, done);
    c.onResult?.call(result);
    return result;
  }
}
