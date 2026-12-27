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
  final stages = <ExamStage>[];
  var n = 0;
  // 拼句后半场不重复前半场出过的句子（摆放题库只有 4～5 题，两式摆放允许重出，第二次是双指令）（EN-T-636）。
  final usedSentences = <String>{};
  final usedPrompts = <String>{};
  for (final t in (u['tasks'] as List? ?? const [])) {
    if (t is! Map) continue;
    final count = (t['count'] as num?)?.toInt() ?? 2;
    if (count < 1) continue;
    final s = seed + n++;
    switch (t['kind']) {
      case 'word_drag':
        final items = wordDragItemsFromUnit(
          unit,
          seed: s,
          count: count,
          minLength: (t['minLen'] as num?)?.toInt() ?? 0,
        );
        if (items.isNotEmpty) {
          stages.add(WordDragStage(WordDragRound(items: items, seed: s)));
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
          stages.add(
            SentenceBlocksStage(SentenceBlocksRound(items: items, seed: s)),
          );
        }
      case 'listen_place':
        final items = listenPlaceItemsFromJson(
          listenPlaceJson,
          unitKey,
          seed: s,
          count: count,
          // 第三式用双指令（听两句摆两个），比课内单指令更有「考」的升级感。
          doubled: t['doubled'] == true,
          exclude: usedPrompts,
        );
        if (items.isNotEmpty) {
          for (final i in items) {
            usedPrompts.add(i.prompt);
            if (i.also != null) usedPrompts.add(i.also!.prompt);
          }
          stages.add(ListenPlaceStage(ListenPlaceRound(items: items, seed: s)));
        }
    }
  }
  if (stages.isEmpty) return null;
  final scroll = u['scroll'] as Map?;
  return ExamHallRound(
    stages: stages,
    examiner: (u['examiner'] as Map?)?['name'] as String? ?? '',
    scrollTitle: scroll?['title'] as String? ?? '',
    scrollText: scroll?['text'] as String? ?? '',
  );
}
