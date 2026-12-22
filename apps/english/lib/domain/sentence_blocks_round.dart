import 'package:shared/game_kit/engines.dart' as kit;
import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 一个句子积木项：整句、词块（按正确顺序，拼回即整句）、音频 id。
/// 每行最多 3 个槽位：390 宽手机上长句也不溢出。
const _slotsPerRow = 3;

class SentenceBlocksItem {
  const SentenceBlocksItem({
    required this.id,
    required this.sentence,
    required this.chunks,
    this.zh = '',
    this.audioId = '',
  });

  final String id;
  final String sentence;
  final List<String> chunks;
  final String zh;
  final String audioId;
}

/// 句子积木一局（R2）：纯 Dart，无 Flutter 依赖。
/// 每句一个共通 DragBuildEngine；拼错已对的块保留，可无限重拼不扣分；
/// 同一句连续答错 2 次自动降档（替学生摆好第一块），降档后后面的句子也先给第一块。
class SentenceBlocksRound {
  SentenceBlocksRound({required List<SentenceBlocksItem> items, this.seed = 0})
    : items = List.unmodifiable(items) {
    if (items.isEmpty) throw ArgumentError('至少一个句子');
    _startItem();
  }

  static const int maxSlots = 8;
  static const int minSlots = 2;
  static const int downgradeAfter = 2;

  final List<SentenceBlocksItem> items;
  final int seed;
  final EnglishKitScorer scorer = EnglishKitScorer();

  int index = 0;
  bool simplified = false;
  bool justSimplified = false;
  int wrongInItem = 0;
  int totalWrong = 0;
  final List<SentenceBlocksItem> learned = [];
  late kit.DragBuildEngine engine;

  SentenceBlocksItem get current => items[index];
  bool get itemDone => engine.completed;
  bool get isFinished => index >= items.length - 1 && itemDone;
  int get total => items.length;

  /// 已拼对并锁定的块数。
  int get filledCorrect {
    final exp = current.chunks;
    if (itemDone) return exp.length;
    final pl = engine.placements;
    var n = 0;
    for (var i = 0; i < exp.length; i++) {
      final p = pl['s$i'];
      if (p != null && _label(p) == exp[i] && engine.isLocked('s$i')) n++;
    }
    return n;
  }

  String _label(String partId) =>
      current.chunks[int.parse(partId.substring(1))];

  void _startItem() {
    final item = items[index];
    final n = item.chunks.length;
    engine = kit.DragBuildEngine();
    engine.start(
      kit.DragBuildConfig(
        onAnswer: scorer.call,
        id: item.id,
        layout: kit.BuildLayout.grid,
        slots: [
          for (var i = 0; i < n; i++)
            kit.DragSlot(
              id: 's$i',
              acceptsKind: const {'seg'},
              row: i ~/ _slotsPerRow,
              col: i % _slotsPerRow,
            ),
        ],
        parts: [
          for (var i = 0; i < n; i++)
            kit.DragPart(id: 'p$i', kind: 'seg', label: item.chunks[i]),
        ],
        // 相同词块可互换：按块上的文字判，不按块编号判。
        judge: (pl) {
          final per = <String, bool>{};
          for (var i = 0; i < n; i++) {
            final p = pl['s$i'];
            per['s$i'] = p != null && _label(p) == item.chunks[i];
          }
          return kit.JudgeResult(
            correct: per.values.every((v) => v),
            perSlot: per,
          );
        },
        lockCorrect: true,
        allowHints: true,
        shuffleSeed: seed + index,
      ),
    );
    wrongInItem = 0;
    if (simplified) _giveFirst();
  }

  void _giveFirst() {
    if (current.chunks.length < 2) return;
    final pl = engine.placements;
    if (pl['s0'] != null && _label(pl['s0']!) == current.chunks.first) return;
    final want = current.chunks.first;
    final usedSet = pl.entries
        .where((e) => e.key != 's0')
        .map((e) => e.value)
        .toSet();
    for (var k = 0; k < current.chunks.length; k++) {
      if (current.chunks[k] == want && !usedSet.contains('p$k')) {
        engine.place('s0', 'p$k');
        return;
      }
    }
  }

  /// 点「检查」（纯逻辑入口，测试用）。返回本次是否拼对。
  bool submit() => noteResult(engine.submit().completed);

  /// 记录一次已由 DragBuildView 提交的结果。返回本次是否拼对。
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

  /// 进入下一句；最后一句无变化。
  void next() {
    if (!itemDone || index >= items.length - 1) return;
    index++;
    _startItem();
  }
}
