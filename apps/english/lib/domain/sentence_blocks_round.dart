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
    this.swap = const [],
    this.tails = const {},
    this.capFirst = false,
  });

  final String id;
  final String sentence;
  final List<String> chunks;
  final String zh;
  final String audioId;

  /// 可以互换位置的词块下标（并列词，如 red and pink、air, water and sun；EN-T-650）。
  /// 这些块的词面不带标点，放在组里任一位置都算对；标点按位置在拼好的整句里补回。
  final List<int> swap;

  /// 互换块各自位置上原本带的标点（逗号、句号）。
  final Map<int, String> tails;

  /// 互换块里含句首词：句首词面小写，拼好的整句里首字母再大写。
  final bool capFirst;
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
      if (p != null && _fits(current, i, _label(p)) && engine.isLocked('s$i')) {
        n++;
      }
    }
    return n;
  }

  String _label(String partId) =>
      current.chunks[int.parse(partId.substring(1))];

  /// 第 [i] 个槽放 [label] 是否对：并列词组里任一位置的词都算对。
  bool _fits(SentenceBlocksItem item, int i, String label) {
    if (item.swap.contains(i)) {
      return item.swap.any((j) => item.chunks[j] == label);
    }
    return label == item.chunks[i];
  }

  /// 本题已拼好的整句（并列词按学生摆的顺序，标点按位置补回）。
  String get builtSentence {
    final item = current;
    final pl = engine.placements;
    final out = <String>[];
    for (var i = 0; i < item.chunks.length; i++) {
      final p = pl['s$i'];
      var w = p == null ? item.chunks[i] : _label(p);
      if (item.swap.contains(i)) {
        if (i == 0 && item.capFirst) {
          w = w[0].toUpperCase() + w.substring(1);
        }
        w += item.tails[i] ?? '';
      }
      out.add(w);
    }
    return out.join(' ');
  }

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
            per['s$i'] = p != null && _fits(item, i, _label(p));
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
    if (pl['s0'] != null && _fits(current, 0, _label(pl['s0']!))) return;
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
