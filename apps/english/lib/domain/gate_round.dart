/// 机关门（WBS 8.3，英语-26；EN-T-616 重做）：句型 2★ 玩法的回合逻辑。
///
/// 每扇门有两条线索：门上的图（词）和门牌上的句型（带空格）。
/// 玩家从三把钥匙（整句）里选一把：词和句型都对才打得开；
/// 选错锁会抖一下、这把钥匙作废，每扇门最多试 [GateRound.maxAttempts] 次，
/// 用完次数这扇门拦下，不扣分，继续下一扇。
/// 通过的门数达到 [GateRound.passNeeded] 时机关门打开。
library;

import 'dart:math';

import 'judge_listen_choose.dart' show JudgeVerdict;

enum GateGuardState { waiting, passed, blocked }

/// 一扇门：[word] 是门上画的词，[pattern] 是门牌句型，
/// [keys] 的第 0 个是正确钥匙（页面洗牌后展示）。
class GateDoor {
  const GateDoor({
    required this.id,
    required this.word,
    required this.pattern,
    required this.keys,
    this.explain = '',
    this.badge = '',
  });

  final String id;
  final String word;
  final String pattern;
  final List<String> keys;
  final String explain;

  /// 门上要显示的大字（如数字 5）；为空时显示 [word] 的配图。
  final String badge;

  String get answer => keys.first;
}

/// 解析 gate_doors.json 某个单元的门；结构不合格的门直接跳过。
List<GateDoor> gateDoorsFromJson(Map<String, dynamic> json, String unitKey) {
  final doors = <GateDoor>[];
  final unit = (json['units'] as Map?)?[unitKey] as Map?;
  for (final raw in (unit?['doors'] as List? ?? const [])) {
    if (raw is! Map) continue;
    final keys = raw['keys'];
    if (raw['id'] is! String ||
        raw['word'] is! String ||
        raw['pattern'] is! String ||
        keys is! List ||
        keys.length < 2 ||
        keys.any((k) => k is! String)) {
      continue;
    }
    doors.add(
      GateDoor(
        id: raw['id'] as String,
        word: raw['word'] as String,
        pattern: raw['pattern'] as String,
        keys: List<String>.from(keys),
        explain: raw['explain'] as String? ?? '',
        badge: raw['badge'] as String? ?? '',
      ),
    );
  }
  return doors;
}

/// 抽门：打乱后上一局出现过的门排到后面（先用没出现过的），再取前 [guards] 扇并重新打乱顺序，
/// 这样「再来一组」不会抽到完全相同的一组（EN-T-674）。
List<GateDoor> _pickDoors(
  List<GateDoor> bank,
  int guards,
  bool shuffleBank,
  int seed,
  Set<String> avoid,
) {
  if (!shuffleBank || bank.length <= guards) return bank.take(guards).toList();
  final rnd = Random(seed);
  final shuffled = [...bank]..shuffle(rnd);
  final fresh = shuffled.where((d) => !avoid.contains(d.id)).toList();
  final old = shuffled.where((d) => avoid.contains(d.id)).toList();
  return ([...fresh, ...old].take(guards).toList())..shuffle(rnd);
}

class GateRound {
  GateRound(
    List<GateDoor> bank, {
    int guards = 3,
    this.maxAttempts = 2,
    int seed = 0,
    bool shuffleBank = false,
    Iterable<String> avoidIds = const [],
  }) : doors = List.unmodifiable(
         _pickDoors(bank, guards, shuffleBank, seed, avoidIds.toSet()),
       ) {
    _states = List.filled(doors.length, GateGuardState.waiting);
    final rnd = Random(seed);
    _order = [
      for (final d in doors) ([...d.keys]..shuffle(rnd)),
    ];
  }

  final List<GateDoor> doors;
  final int maxAttempts;
  late final List<GateGuardState> _states;
  late final List<List<String>> _order;
  int _current = 0;
  int _attempts = 0;
  final Set<String> _spent = {};

  List<GateGuardState> get states => List.unmodifiable(_states);
  int get currentIndex => _current;
  int get total => doors.length;
  bool get finished => _current >= doors.length;
  GateDoor? get currentDoor => finished ? null : doors[_current];

  /// 当前门的钥匙（已洗牌）。
  List<String> get keys => finished ? const [] : _order[_current];

  /// 这扇门已经试错、不能再选的钥匙。
  Set<String> get spentKeys => Set.unmodifiable(_spent);

  int get passedCount =>
      _states.where((s) => s == GateGuardState.passed).length;

  /// 一次就开门的数量（错过再对的不算），结算星级按它算。
  int get firstTryCount => _firstTry;
  int _firstTry = 0;

  /// 需通过的门数：总数的 2/3 向上取整，至少 1。
  int get passNeeded =>
      doors.isEmpty ? 0 : ((doors.length * 2 + 2) ~/ 3).clamp(1, doors.length);

  /// 机关门是否已打开（全部门走完且通过数达标）。
  bool get gateOpen =>
      finished && doors.isNotEmpty && passedCount >= passNeeded;

  /// 选当前门的一把钥匙；选过的错钥匙再点不消耗次数（invalid）。
  /// 这扇门走完（开门或被拦下）后不会自动前进，由 [next] 前进。
  JudgeVerdict pick(String key) {
    final d = currentDoor;
    if (d == null || _doorDone || _spent.contains(key)) {
      return JudgeVerdict.invalid;
    }
    if (key == d.answer) {
      _states[_current] = GateGuardState.passed;
      if (_attempts == 0) _firstTry++;
      return JudgeVerdict.correct;
    }
    _spent.add(key);
    if (++_attempts >= maxAttempts) {
      _states[_current] = GateGuardState.blocked;
    }
    return JudgeVerdict.wrong;
  }

  /// 当前这扇门已经有结果（开了或被拦下）。
  bool get _doorDone =>
      !finished && _states[_current] != GateGuardState.waiting;
  bool get doorDone => _doorDone;

  /// 走向下一扇门。
  void next() {
    if (!_doorDone) return;
    _current++;
    _attempts = 0;
    _spent.clear();
  }
}
