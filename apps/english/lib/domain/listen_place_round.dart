import 'package:shared/game_kit/engines.dart' as kit;
import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 场景里的一个摆放位置。
class ListenPlaceSlot {
  const ListenPlaceSlot({required this.id, required this.label, this.zh = ''});
  final String id;
  final String label;
  final String zh;
}

/// 一道听音摆放题：听指令，把目标物品摆到目标位置。
class ListenPlaceItem {
  const ListenPlaceItem({
    required this.item,
    required this.slot,
    required this.prompt,
    required this.options,
    required this.slots,
    this.audioId = '',
    this.also,
  });

  final String item;
  final String slot;
  final String prompt;
  final List<String> options;
  final List<ListenPlaceSlot> slots;
  final String audioId;

  /// 双指令：同一题再听一句（如 Point to your ear. 再 Wave your arm.），两句都摆对才算对。
  final ListenPlaceItem? also;

  /// 本题要摆的位置（单指令 1 个，双指令 2 个）。
  List<String> get targets => [slot, if (also != null) also!.slot];

  /// 本题要依次播放的音频（单指令 1 句，双指令 2 句）。
  List<String> get audioIds => [audioId, if (also != null) also!.audioId];

  /// 屏幕上可看的整句文字。
  String get fullPrompt => also == null ? prompt : '$prompt  ${also!.prompt}';
}

/// 听音摆放一局（R3）：纯 Dart。每题一个共通 DragBuildEngine，场景位置为槽、物品为块。
/// 摆错位置场景里看得见，可无限重摆不扣分；同一题连续摆错 2 次自动降档（只留目标物品，拿走干扰物），
/// 降档后后面的题也只留目标物品。
class ListenPlaceRound {
  ListenPlaceRound({required List<ListenPlaceItem> items, this.seed = 0})
    : items = List.unmodifiable(items) {
    if (items.isEmpty) throw ArgumentError('至少一道题');
    _startItem();
  }

  static const int downgradeAfter = 2;

  final List<ListenPlaceItem> items;
  final int seed;
  final EnglishKitScorer scorer = EnglishKitScorer();

  int index = 0;
  bool simplified = false;
  bool justSimplified = false;
  int wrongInItem = 0;
  int totalWrong = 0;

  /// 一次就摆对（本题没有摆错过）的题数；结算的「首次答对」按它算，
  /// 不再用 总题数 − 摆错次数（同一题摆错多次会被重复扣，全对也可能显示 0）。
  int firstTryCorrect = 0;

  /// 看过整句文字才摆对的题数（不算一次答对）。
  int textAssists = 0;
  final List<ListenPlaceItem> learned = [];
  late kit.DragBuildEngine engine;

  ListenPlaceItem get current => items[index];
  bool get itemDone => engine.completed;
  bool get isFinished => index >= items.length - 1 && itemDone;
  int get total => items.length;

  void _startItem() {
    final item = items[index];
    // 降档：场景只留目标位置和一个别的位置，物品只留目标和一个干扰物（引擎要求物品不少于位置）。
    final targets = item.targets;
    final slotList = simplified
        ? [
            for (final t in targets) item.slots.firstWhere((s) => s.id == t),
            item.slots.firstWhere((s) => !targets.contains(s.id)),
          ]
        : item.slots;
    final opts = simplified
        ? item.options.take(slotList.length).toList()
        : item.options;
    engine = kit.DragBuildEngine();
    engine.start(
      kit.DragBuildConfig(
        onAnswer: scorer.call,
        id: item.item,
        layout: kit.BuildLayout.grid,
        slots: [
          for (var i = 0; i < slotList.length; i++)
            kit.DragSlot(
              id: slotList[i].id,
              acceptsKind: const {'item'},
              row: 0,
              col: i,
              // 位置名写英文（听到什么就找什么），不直接写中文答案。
              label: slotList[i].label.isEmpty ? null : slotList[i].label,
            ),
        ],
        // 物品牌不写词：写了词就能对着中文位置名对号入座，不用听（重玩发现）。
        // 每张牌都是同样的「指」，听到指令后把一张放到对应的位置，只放一个。
        parts: [
          for (var i = 0; i < opts.length; i++)
            kit.DragPart(id: opts[i], kind: 'item', label: '指'),
        ],
        // 只放指令说的张数（单指令 1 张、双指令 2 张），且都放在被指的位置才算对；摆在别处、放了多张都不算，场景里看得见。
        judge: (pl) {
          final ok =
              pl.length == targets.length && targets.every((t) => pl[t] != null);
          return kit.JudgeResult(
            correct: ok,
            perSlot: {for (final t in targets) t: ok},
          );
        },
        lockCorrect: true,
        allowHints: true,
        shuffleSeed: seed + index,
      ),
    );
    wrongInItem = 0;
  }

  /// 点「检查」（纯逻辑入口，测试用）。返回本次是否摆对。
  bool submit() => noteResult(engine.submit().completed);

  /// 记录一次已提交的结果。返回本次是否摆对。
  /// [usedText]：本题看过整句文字，照着摆不算「一次答对」（不用真听也能过）。
  bool noteResult(bool completed, {bool usedText = false}) {
    justSimplified = false;
    if (completed) {
      learned.add(current);
      if (current.also != null) learned.add(current.also!);
      if (wrongInItem == 0 && !usedText) firstTryCorrect++;
      if (usedText) textAssists++;
      return true;
    }
    wrongInItem++;
    totalWrong++;
    if (wrongInItem >= downgradeAfter && !simplified) {
      simplified = true;
      justSimplified = true;
      _startItem();
    }
    return false;
  }

  /// 进入下一题；最后一题无变化。
  void next() {
    if (!itemDone || index >= items.length - 1) return;
    index++;
    _startItem();
  }
}
