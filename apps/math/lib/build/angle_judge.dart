// 第 5 单元 B6「角卡拼搭」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B6）。
// 部件：直角卡、半直角卡；按拼出的角所在区间判定。本册只认识直角、锐角、钝角，
// 度数只在判定内部使用，不出现在题面、提示与结果里。
import 'dart:convert';

/// 直角卡、半直角卡的内部角度（仅判定用，不展示）。
const int rightCardUnit = 90;
const int halfCardUnit = 45;

/// 每题最多摆放的卡片数（槽位上限，game-kit §10.1 槽位 ≤ 12）。
const int angleMaxCards = 6;

enum AngleTarget { acute, right, obtuse }

/// 拼出的角的类别；平角及更大不属于本册范围，记为 other。
enum AngleKind { empty, acute, right, obtuse, other }

class AngleItem {
  const AngleItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.target,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;
  final AngleTarget target;
  final String? hint;
}

class AngleResult {
  const AngleResult({required this.correct, required this.kind});
  final bool correct;

  /// 学生当前拼出的角的类别；只用于提示，不显示目标与度数。
  final AngleKind kind;
}

/// 空盘 empty；小于直角 acute；等于直角 right；大于直角且小于平角 obtuse；平角及以上 other。
AngleKind classifyAngle({required int rightCards, required int halfCards}) {
  if (rightCards < 0 || halfCards < 0) {
    throw ArgumentError('卡片数不能为负');
  }
  final total = rightCards * rightCardUnit + halfCards * halfCardUnit;
  if (total == 0) return AngleKind.empty;
  if (total < 90) return AngleKind.acute;
  if (total == 90) return AngleKind.right;
  if (total < 180) return AngleKind.obtuse;
  return AngleKind.other;
}

/// 判定：多种摆法只要角的类别符合就对（如直角可用 1 张直角卡或 2 张半直角卡）。
AngleResult judgeAngle(
  AngleItem item, {
  required int rightCards,
  required int halfCards,
}) {
  final kind = classifyAngle(rightCards: rightCards, halfCards: halfCards);
  final ok = switch (item.target) {
    AngleTarget.acute => kind == AngleKind.acute,
    AngleTarget.right => kind == AngleKind.right,
    AngleTarget.obtuse => kind == AngleKind.obtuse,
  };
  return AngleResult(correct: ok, kind: kind);
}

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');
final RegExp _degreePattern = RegExp(r'\d\s*[°度]');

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
    final target = switch (e['target']) {
      'acute' => AngleTarget.acute,
      'right' => AngleTarget.right,
      'obtuse' => AngleTarget.obtuse,
      _ => throw FormatException('$id：target 须为 acute、right 或 obtuse'),
    };
    final hint = e['hint'] as String?;
    if (_degreePattern.hasMatch(prompt) ||
        _degreePattern.hasMatch(hint ?? '')) {
      throw FormatException('$id：题面与提示不得出现具体度数');
    }
    items.add(
      AngleItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        target: target,
        hint: hint,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
