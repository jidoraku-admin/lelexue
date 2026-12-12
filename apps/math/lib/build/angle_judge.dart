// 第 5 单元 B6「角卡拼搭」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B6）。
// 部件：直角卡、半直角卡；按角度区间判定，不出现具体度数（本册只认识直角、锐角、钝角）。
// 内部以「半直角」为单位：半直角卡 = 1，直角卡 = 2；0 < 锐角 < 2，直角 = 2，2 < 钝角 < 4。
import 'dart:convert';

/// 每种卡最多可摆张数（上限避免出现平角、周角等本册不学的角）。
const int angleMaxCards = 3;

enum AngleTarget { acute, right, obtuse }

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

  /// 学生当前摆出的角的类别；null 表示空盘或超出本册范围（≥ 平角）。只用于提示，不显示目标。
  final AngleTarget? kind;
}

/// [rightCards]、[halfCards] 为学生摆出的直角卡、半直角卡张数。
AngleResult judgeAngle(AngleItem item, int rightCards, int halfCards) {
  if (rightCards < 0 || halfCards < 0) {
    throw ArgumentError('卡片张数不能为负');
  }
  final units = rightCards * 2 + halfCards;
  final AngleTarget? kind = units <= 0
      ? null
      : units < 2
          ? AngleTarget.acute
          : units == 2
              ? AngleTarget.right
              : units < 4
                  ? AngleTarget.obtuse
                  : null;
  return AngleResult(correct: kind != null && kind == item.target, kind: kind);
}

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');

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
    items.add(
      AngleItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        target: target,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
