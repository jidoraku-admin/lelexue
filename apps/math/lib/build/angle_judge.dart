// 第 5 单元 B6「角卡拼搭」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B6）。
// 部件：直角卡（2 份）、半直角卡（1 份），沿同一顶点依次拼出一个角；按总份数落入的区间判定角的类型。
// 界面与反馈不出现具体度数（本册只认识直角、锐角、钝角）。
import 'dart:convert';

/// 卡片对应的份数：半直角卡 1 份，直角卡 2 份（1 份 = 半个直角）。
const Map<String, int> angleCardUnits = {'half': 1, 'right': 2};

/// 槽位上限（设计稿 §四：第 5 单元 ≤6）。
const int angleMaxSlots = 4;

/// 直角所占份数；小于它为锐角，大于它且小于平角（4 份）为钝角。
const int angleRightUnits = 2;
const int angleStraightUnits = 4;

enum AngleKind { acute, right, obtuse }

class AngleItem {
  const AngleItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.target,
    required this.allowedCards,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;
  final AngleKind target;

  /// 本题可用的卡片种类（half / right 的非空子集）。
  final List<String> allowedCards;
  final String? hint;
}

class AngleResult {
  const AngleResult({required this.correct, required this.units});
  final bool correct;

  /// 学生当前拼出的总份数；只用于「小了/大了」方向提示，不显示目标。
  final int units;
}

/// 总份数对应的角类型；0 份或 ≥ 平角（4 份）不是本册认识的角，返回 null。
AngleKind? angleKindOf(int units) {
  if (units <= 0 || units >= angleStraightUnits) return null;
  if (units < angleRightUnits) return AngleKind.acute;
  if (units == angleRightUnits) return AngleKind.right;
  return AngleKind.obtuse;
}

/// [cards] 为学生摆出的卡片种类。出现不允许的种类、或超过槽位上限，一律判错。
AngleResult judgeAngle(AngleItem item, List<String> cards) {
  var total = 0;
  var legal = cards.length <= angleMaxSlots;
  for (final c in cards) {
    final u = angleCardUnits[c];
    if (u == null || !item.allowedCards.contains(c)) {
      legal = false;
      continue;
    }
    total += u;
  }
  return AngleResult(
    correct: legal && angleKindOf(total) == item.target,
    units: total,
  );
}

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');

/// 目标角在槽位上限内、用允许的卡片是否拼得出（穷举）。
bool _reachable(AngleKind target, List<String> allowed) {
  bool go(int slotsLeft, int total) {
    if (angleKindOf(total) == target) return true;
    if (slotsLeft == 0) return false;
    for (final c in allowed) {
      if (go(slotsLeft - 1, total + angleCardUnits[c]!)) return true;
    }
    return false;
  }

  return go(angleMaxSlots, 0);
}

/// 解析 math-g3-unit05-build-items.json。格式不合法抛 [FormatException]。
List<AngleItem> parseAngleItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <AngleItem>[];
  final seen = <String>{};
  for (final e in decoded['items'] as List) {
    if (e is! Map<String, dynamic>) {
      throw const FormatException('每个 item 必须是对象');
    }
    final id = e['id'];
    final kp = e['knowledgePoint'];
    final prompt = e['prompt'];
    if (id is! String || kp is! String || prompt is! String) {
      throw const FormatException('id、knowledgePoint、prompt 必须是字符串');
    }
    if (e['itemType'] != 'math.build' || e['variant'] != 'B6') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 B6');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!_kpPattern.hasMatch(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final target = AngleKind.values.asNameMap()[e['target']];
    if (target == null) {
      throw FormatException('$id：target 须为 acute/right/obtuse');
    }
    final cards = e['allowedCards'];
    if (cards is! List ||
        cards.isEmpty ||
        cards.any((c) => c is! String || !angleCardUnits.containsKey(c))) {
      throw FormatException('$id：allowedCards 须为 half/right 的非空子集');
    }
    final allowed = cards.cast<String>();
    if (!_reachable(target, allowed)) {
      throw FormatException('$id：在 $angleMaxSlots 个槽位内无法拼出目标角');
    }
    items.add(
      AngleItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        target: target,
        allowedCards: allowed,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
