import 'exam_hall_round.dart';
import 'listen_place_adapter.dart';
import 'listen_place_round.dart';
import 'sentence_blocks_adapter.dart';
import 'sentence_blocks_round.dart';
import 'unit.dart';
import 'word_drag_adapter.dart';
import 'word_drag_round.dart';

/// 考场切磋（R11，决定 0082）：从 exam_hall.json 的 `units[<unitKey>]` 读考官、古籍页与任务列表，
/// 每个任务按类型引用 R1–R3 的数据转为一式；代码里不写死任何课的内容。
/// 无该单元、任务类型未知或该式取不到题时跳过；没有任何一式则返回 null。
/// 任务：`{kind: word_drag|sentence_blocks|listen_place, count: 题数(默认 2)}`。
ExamHallRound? examHallFromData({
  required Map<String, dynamic> examJson,
  required String unitKey,
  required Unit unit,
  required Map<String, dynamic> unitJson,
  required Map<String, dynamic> listenPlaceJson,
  int seed = 0,
}) {
  final u = (examJson['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return null;
  // 摆放题库小（U1 只有 10 条），拼句题库大：先排好摆放式，再让拼句式避开摆放出过的句子，
  // 这样同一句话不会在拼句式和摆放式里各出现一次（EN-T-680）。最后仍按任务顺序组装。
  final tasks = <(int, Map, int)>[];
  var n = 0;
  for (final t in (u['tasks'] as List? ?? const [])) {
    if (t is! Map) continue;
    final count = (t['count'] as num?)?.toInt() ?? 2;
    if (count < 1) continue;
    tasks.add((count, t, seed + n++));
  }
  final byIndex = <int, ExamStage>{};
  final usedPrompts = <String>{};
  for (var k = 0; k < tasks.length; k++) {
    final (count, t, s) = tasks[k];
    if (t['kind'] != 'listen_place') continue;
    final items = listenPlaceItemsFromJson(
      listenPlaceJson,
      unitKey,
      seed: s,
      count: count,
      // 第三式用双指令（听两句摆两个），比课内单指令更有「考」的升级感。
      doubled: t['doubled'] == true,
      exclude: usedPrompts,
    );
    if (items.isEmpty) continue;
    for (final i in items) {
      usedPrompts.add(i.prompt);
      if (i.also != null) usedPrompts.add(i.also!.prompt);
    }
    byIndex[k] = ListenPlaceStage(ListenPlaceRound(items: items, seed: s));
  }
  // 拼句后半场不重复前半场出过的句子，也避开摆放式的指令。
  final usedSentences = <String>{...usedPrompts};
  for (var k = 0; k < tasks.length; k++) {
    final (count, t, s) = tasks[k];
    switch (t['kind']) {
      case 'word_drag':
        final items = wordDragItemsFromUnit(
          unit,
          seed: s,
          count: count,
          minLength: (t['minLen'] as num?)?.toInt() ?? 0,
        );
        if (items.isNotEmpty) {
          byIndex[k] = WordDragStage(WordDragRound(items: items, seed: s));
        }
      case 'sentence_blocks':
        final items = sentenceBlocksItemsFromUnitJson(
          unitJson,
          seed: s,
          count: count,
          tier: t['tier'] as String?,
          exclude: usedSentences,
        );
        if (items.isNotEmpty) {
          usedSentences.addAll([for (final i in items) i.sentence]);
          byIndex[k] = SentenceBlocksStage(
            SentenceBlocksRound(items: items, seed: s),
          );
        }
    }
  }
  final stages = <ExamStage>[
    for (var k = 0; k < tasks.length; k++)
      if (byIndex[k] != null) byIndex[k]!,
  ];
  if (stages.isEmpty) return null;
  final scroll = u['scroll'] as Map?;
  return ExamHallRound(
    stages: stages,
    examiner: (u['examiner'] as Map?)?['name'] as String? ?? '',
    scrollTitle: scroll?['title'] as String? ?? '',
    scrollText: scroll?['text'] as String? ?? '',
  );
}
