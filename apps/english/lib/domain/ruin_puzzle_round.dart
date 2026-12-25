import 'package:shared/game_kit/engines.dart' as kit;
import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 遗迹里的一段话：碎片按正确顺序排列，拼回即整段。
class RuinPassage {
  const RuinPassage({
    required this.id,
    required this.title,
    required this.chunks,
    this.zh = '',
    this.groups = const [],
  });

  final String id;
  final String title;
  final List<String> chunks;
  final String zh;

  /// 可互换的碎片序号组（组内顺序都算对）。
  final List<List<int>> groups;

  String get text => chunks.join(' ');
}

/// 拼修复一局（R7）：纯 Dart。每段一个共通 SortEngine；
/// 拼错可无限重拼、不扣分；对的碎片会锁住。
/// 同一段连续拼错 2 次降档：把第一块先摆到最上面并给出提示，后面的段也先摆好第一块。
class RuinPuzzleRound {
  RuinPuzzleRound({required List<RuinPassage> passages, this.seed = 0})
    : passages = List.unmodifiable(passages) {
    if (passages.isEmpty) throw ArgumentError('至少一段');
    for (final p in passages) {
      if (p.chunks.length < 3 || p.chunks.length > 8) {
        throw ArgumentError('每段碎片须为 3 至 8 块：${p.id}');
      }
    }
    _startItem();
  }

  static const int downgradeAfter = 2;

  final List<RuinPassage> passages;
  final int seed;
  final EnglishKitScorer scorer = EnglishKitScorer();

  int index = 0;
  bool simplified = false;
  bool justSimplified = false;
  int wrongInItem = 0;
  int totalWrong = 0;
  final List<RuinPassage> learned = [];
  late kit.SortEngine engine;

  RuinPassage get current => passages[index];
  bool get itemDone => engine.completed;
  bool get isFinished => index >= passages.length - 1 && itemDone;
  int get total => passages.length;

  /// 碎片 id 对应的文字。
  String labelOf(String id) => current.chunks[int.parse(id.substring(1))];

  void _startItem() {
    final p = passages[index];
    final n = p.chunks.length;
    engine = kit.SortEngine();
    engine.start(
      kit.SortConfig(
        onAnswer: scorer.call,
        id: p.id,
        items: [
          for (var i = 0; i < n; i++)
            kit.SortItem(id: 'c$i', label: p.chunks[i]),
        ],
        expectedOrder: [for (var i = 0; i < n; i++) 'c$i'],
        shuffleSeed: seed + index,
        groups: [
          for (final g in p.groups) [for (final i in g) 'c$i'],
        ],
        lockCorrect: true,
        allowHints: false,
      ),
    );
    wrongInItem = 0;
    if (simplified) _giveFirst();
  }

  void _giveFirst() {
    final at = engine.order.indexOf('c0');
    if (at > 0) engine.move(at, 0);
  }

  /// 当前被锁住的位置（从 1 起数），按从上到下排列；界面提示据此写，不猜。
  List<int> get lockedPositions => [
    for (var i = 0; i < engine.order.length; i++)
      if (engine.isLocked(engine.order[i])) i + 1,
  ];

  /// 点「检查」（纯逻辑入口，测试用）。返回本次是否拼对。
  bool submit() => noteResult(engine.submit().completed);

  /// 记录一次已由 SortOrderView 提交的结果。返回本次是否拼对。
  bool noteResult(bool completed) {
    justSimplified = false;
    if (completed) {
      learned.add(current);
      return true;
    }
    wrongInItem++;
    totalWrong++;
    if (wrongInItem >= downgradeAfter && !simplified) {
      simplified = true;
      justSimplified = true;
      _giveFirst();
    }
    return false;
  }

  /// 进入下一段；最后一段无变化。
  void next() {
    if (!itemDone || index >= passages.length - 1) return;
    index++;
    _startItem();
  }
}
