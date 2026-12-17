/// 练习一组的出题排序（EN-T-244，english-learn-first-design §5 A5「换感官」）。
///
/// 依据：同一词或句型在一组内至少出现两种形式；同一题型连续不超过 [maxRun] 题。
/// 纯逻辑，不读写存储、不读时钟；排序稳定、可复现（无随机）。
library;

/// 一组中的一道题：只关心题型与知识点，不关心题面。
class GroupItem {
  const GroupItem({required this.id, required this.form, required this.point});

  final String id;

  /// 题型（如 pick_image、listen_pick、build_sentence）。
  final String form;

  /// 知识点（词或句型）编号。
  final String point;
}

/// 同一题型连续的最大题数。
const int maxRun = 3;

/// 按「同一题型连续不超过 [maxRun]」重排 [items]，尽量保持原顺序。
///
/// 贪心：每步取原顺序中第一道不会让连续超限的题；若剩余全是同一题型（无解），
/// 则按原顺序放入，不丢题、不抛异常。
List<GroupItem> arrangeGroup(List<GroupItem> items) {
  final rest = List<GroupItem>.of(items);
  final out = <GroupItem>[];
  while (rest.isNotEmpty) {
    var pick = 0;
    if (_runLength(out) >= maxRun) {
      final last = out.last.form;
      final i = rest.indexWhere((e) => e.form != last);
      if (i >= 0) pick = i;
    }
    out.add(rest.removeAt(pick));
  }
  return out;
}

int _runLength(List<GroupItem> out) {
  if (out.isEmpty) return 0;
  var n = 0;
  for (var i = out.length - 1; i >= 0 && out[i].form == out.last.form; i--) {
    n++;
  }
  return n;
}

/// 出现在本组、却只有一种题型的知识点（应换感官再出一次）。
List<String> singleFormPoints(List<GroupItem> items) {
  final forms = <String, Set<String>>{};
  for (final e in items) {
    forms.putIfAbsent(e.point, () => <String>{}).add(e.form);
  }
  return [
    for (final e in forms.entries)
      if (e.value.length < 2) e.key,
  ];
}
