import 'guess_sort_adapter.dart';
import 'sort_box_round.dart';

/// 听词收进盒子（EN-T-394 ②）：复用 guess_sort.json 的 `units[<unitKey>].sets`，
/// 一组一局：物品是 items，盒子是 groups 的 label。没有可用组返回 null。
List<SortItem>? sortBoxItemsFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int setIndex = 0,
}) {
  final sets = sortSetsFromJson(json, unitKey);
  if (sets.isEmpty) return null;
  final s = sets[setIndex % sets.length];
  final labels = {for (final g in s.groups) g.id: g.label};
  return [
    for (final i in s.items)
      SortItem(
        id: i.id,
        label: i.word,
        category: labels[i.group] ?? i.group,
        audioId: i.word,
      ),
  ];
}
