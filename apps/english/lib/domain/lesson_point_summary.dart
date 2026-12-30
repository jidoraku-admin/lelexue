import 'package:shared/mastery_loop.dart';
import 'package:shared/widgets/settlement_panel.dart'
    show SettlementLearnedItem;

import 'item_result.dart';
import 'kp_codes.dart';

/// 课末按知识点小结（EN-T-802，每课掌握闭环 S-83-a）：把本课各关的词句首答按知识点汇总，
/// 每点 ≥3 次作答且首答对率 ≥80% 为「学会了」，否则「还需再练」，不到 3 次是「再练几题就能确认」。
List<SettlementLearnedItem> lessonPointSummary(
  List<List<ItemResult>> stageItems,
  KpCodes codes, {
  required String unitNo,
}) {
  final run = MasteryRun();
  final order = <String>[];
  for (final items in stageItems) {
    for (final it in items) {
      final kp = codes.codeOf(it.text, unit: unitNo);
      if (kp == null) continue;
      if (!order.contains(kp)) order.add(kp);
      run.record(
        PointAnswer(
          knowledgePointId: kp,
          questionId: '${items.hashCode}:${it.text}',
          correct: it.firstTry,
        ),
      );
    }
  }
  return run.summary(order).toLearnedItems((id) => codes.names[id] ?? id);
}
