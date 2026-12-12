// 第 5 单元 B6「角卡拼搭」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B6）。
// 部件：直角卡（2 单位）、半直角卡（1 单位）；一个单位 = 半个直角。
// 按角度区间判定：锐角 < 1 个直角，直角 = 1 个直角，钝角 > 1 个直角且小于平角。
// 题面与反馈不出现具体度数（本册只认识直角、锐角、钝角）。
import 'dart:convert';

const int rightCardUnits = 2;
const int halfRightCardUnits = 1;

/// 搭出的角最大单位数：4 个单位为平角，不属于本册的锐角、直角、钝角，视为非法。
const int angleMaxUnits = 3;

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
  const AngleResult({required this.correct, required this.units});
  final bool correct;

  /// 当前摆出的总单位数；只用于提示，不显示目标。
  final int units;
}

/// [rights] 为直角卡张数，[halves] 为半直角卡张数。空盘与达到平角判错。
AngleResult judgeAngle(
  AngleItem item, {
  required int rights,
  required int halves,
}) {
  final units = rights * rightCardUnits + halves * halfRightCardUnits;
  final legal =
      rights >= 0 && halves >= 0 && units > 0 && units <= angleMaxUnits;
  final ok = switch (item.target) {
    AngleTarget.acute => units < rightCardUnits,
    AngleTarget.right => units == rightCardUnits,
    AngleTarget.obtuse => units > rightCardUnits,
  };
  return AngleResult(correct: legal && ok, units: units);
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
    if (RegExp(r'\d\s*(°|度)').hasMatch(jsonEncode(e))) {
      throw FormatException('$id：题面不得出现具体度数');
    }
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
