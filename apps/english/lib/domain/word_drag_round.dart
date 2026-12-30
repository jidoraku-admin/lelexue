import 'item_result.dart';
import 'package:shared/game_kit/engines.dart' as kit;
import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 一个拖拼项：词、中文义、拖拼块（拼回即词）、图标与音频 id。
/// 每行最多 4 个槽位：每格 70 宽，390 宽手机上长词也不溢出。
const _slotsPerRow = 4;

class WordDragItem {
  const WordDragItem({
    required this.id,
    required this.word,
    required this.parts,
    this.zh = '',
    this.iconId = '',
    this.audioId = '',
  });

  final String id;
  final String word;
  final String zh;
  final List<String> parts;
  final String iconId;
  final String audioId;
}

/// 词卡拖拼一局（R1）：纯 Dart，无 Flutter 依赖。
/// 每词一个共通 DragBuildEngine；拼错已对的块保留，可无限重拼不扣分；
/// 同一词连续答错 2 次自动降档（替学生摆好第一块），降档后后面的词也先给第一块。
class WordDragRound {
  WordDragRound({required List<WordDragItem> items, this.seed = 0})
    : items = List.unmodifiable(items) {
    if (items.isEmpty) throw ArgumentError('至少一个词');
    _startWord();
  }

  static const int maxSlots = 12;
  static const int downgradeAfter = 2;

  final List<WordDragItem> items;
  final int seed;
  final EnglishKitScorer scorer = EnglishKitScorer();

  int index = 0;
  bool simplified = false;
  bool justSimplified = false;
  int wrongInWord = 0;
  int totalWrong = 0;

  /// 本词是否点过提示，以及整局点了几次提示（提示按需点按钮才出，用过就不算一次拼对）。
  bool hintedInWord = false;
  int totalHints = 0;

  /// 一次就拼对的词数（结算页星级用）。
  int firstTryCorrect = 0;
  final List<WordDragItem> learned = [];

  /// 每个词的首答结果（EN-T-802），与 [learned] 一一对应。
  final List<ItemResult> itemResults = [];
  late kit.DragBuildEngine engine;

  WordDragItem get current => items[index];

  /// 难度阶段（EN-T-507）：0 看图+词形提示，1 看图但不亮词，2 只听音拼词（无图无中文）。
  /// 一局平均分成三段，随词序递进；不足三个词时全部是 0。
  int get stage =>
      items.length < 3 ? 0 : (index * 3 ~/ items.length).clamp(0, 2);

  /// 听音阶段的干扰字母：取同局里和本词只差一个字母的词（如 big/pig）差异处的字母，
  /// 没有就取别的词里本词没有的字母；没有可用的返回 null。
  String? get distractor {
    final w = current.word.toLowerCase();
    for (final o in items) {
      final ow = o.word.toLowerCase();
      if (ow == w || ow.length != w.length) continue;
      var diff = -1, n = 0;
      for (var i = 0; i < w.length; i++) {
        if (w[i] != ow[i]) {
          n++;
          diff = i;
        }
      }
      if (n == 1 && !current.parts.contains(ow[diff])) return ow[diff];
    }
    for (final o in items) {
      for (final ch in o.word.toLowerCase().split('')) {
        if (RegExp(r'^[a-z]$').hasMatch(ch) && !current.parts.contains(ch)) {
          return ch;
        }
      }
    }
    return null;
  }

  /// 记一次提示（不算答错，但这个词不再算「一次拼对」）。
  void noteHint() {
    hintedInWord = true;
    totalHints++;
  }

  bool get wordDone => engine.completed;
  bool get isFinished => index >= items.length - 1 && wordDone;
  int get total => items.length;

  /// 已拼对的块数（图标「长」出来的程度）。
  int get filledCorrect {
    final exp = current.parts;
    if (wordDone) return exp.length;
    final pl = engine.placements;
    var n = 0;
    for (var i = 0; i < exp.length; i++) {
      final p = pl['s$i'];
      if (p != null && _label(p) == exp[i] && engine.isLocked('s$i')) n++;
    }
    return n;
  }

  String _label(String partId) => current.parts[int.parse(partId.substring(1))];

  void _startWord() {
    final item = items[index];
    final n = item.parts.length;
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
            kit.DragPart(id: 'p$i', kind: 'seg', label: item.parts[i]),
        ],
        // 相同字母的块可互换：按块上的字母判，不按块编号判。
        judge: (pl) {
          final per = <String, bool>{};
          for (var i = 0; i < n; i++) {
            final p = pl['s$i'];
            per['s$i'] = p != null && _label(p) == item.parts[i];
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
    wrongInWord = 0;
    hintedInWord = false;
    if (simplified) _giveFirst();
  }

  /// 降档：把第一块替学生摆好（不计错）。
  void _giveFirst() {
    if (current.parts.length < 2) return;
    final pl = engine.placements;
    if (pl['s0'] != null && _label(pl['s0']!) == current.parts.first) return;
    final want = current.parts.first;
    final used = pl.entries.where((e) => e.key != 's0').map((e) => e.value);
    final usedSet = used.toSet();
    for (var k = 0; k < current.parts.length; k++) {
      if (current.parts[k] == want && !usedSet.contains('p$k')) {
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
      final first = wrongInWord == 0 && !hintedInWord;
      if (first) firstTryCorrect++;
      itemResults.add(ItemResult(current.word, firstTry: first));
      learned.add(current);
      return true;
    }
    wrongInWord++;
    totalWrong++;
    if (wrongInWord >= downgradeAfter && !simplified) {
      simplified = true;
      justSimplified = true;
      _giveFirst();
    }
    return false;
  }

  /// 进入下一个词；最后一词无变化。
  void next() {
    if (!wordDone || index >= items.length - 1) return;
    index++;
    _startWord();
  }
}
