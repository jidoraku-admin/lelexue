// 第 5 单元 R4b「生活里找角」判定与题目模型（MA-61；要求页 r04-line-and-angle.md）。
// 画面给出生活物体上的几个角，学生点出所有符合题目要求的角（锐角、直角或钝角）。
// 判定只比数据：每个角的度数、直角容差都由数据给；界面不显示度数，反馈只说方向。
import 'dart:convert';

import '../catalog/kp_id.dart';
import 'angle_judge.dart' show AngleTarget;

const int findAngleDefaultGroupSize = 5;

/// 直角容差缺省值（度）。
const double findAngleDefaultToleranceDeg = 3;

class FindAngleCorner {
  const FindAngleCorner({
    required this.id,
    required this.label,
    required this.degrees,
  });
  final String id;

  /// 角所在的位置说明（文字，如「书本的一角」）；没有图片素材时也能读懂。
  final String label;
  final double degrees;
}

class FindAngleItem {
  const FindAngleItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.target,
    required this.corners,
    this.toleranceDeg = findAngleDefaultToleranceDeg,
    this.hint,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;
  final AngleTarget target;
  final List<FindAngleCorner> corners;
  final double toleranceDeg;
  final String? hint;

  /// 题目要求下应当被点出的角。
  Set<String> get answerIds => {
    for (final c in corners)
      if (classifyAngle(c.degrees, toleranceDeg) == target) c.id,
  };
}

/// 按度数与直角容差分类：|度数−90| ≤ 容差为直角，更小为锐角，更大为钝角。
AngleTarget classifyAngle(double degrees, double toleranceDeg) {
  if ((degrees - 90).abs() <= toleranceDeg) return AngleTarget.right;
  return degrees < 90 ? AngleTarget.acute : AngleTarget.obtuse;
}

class FindAngleResult {
  const FindAngleResult({
    required this.correct,
    required this.missing,
    required this.extra,
  });
  final bool correct;

  /// 漏点的个数、多点的个数；只用于方向提示，不泄露哪一个。
  final int missing;
  final int extra;
}

/// [selected] 为学生点出的角 id（顺序无关；未知 id 算多点）。
FindAngleResult judgeFindAngle(FindAngleItem item, Set<String> selected) {
  final answer = item.answerIds;
  final missing = answer.difference(selected).length;
  final extra = selected.difference(answer).length;
  return FindAngleResult(
    correct: missing == 0 && extra == 0,
    missing: missing,
    extra: extra,
  );
}

const Map<String, AngleTarget> _targetByName = {
  'acute': AngleTarget.acute,
  'right': AngleTarget.right,
  'obtuse': AngleTarget.obtuse,
};

const Map<AngleTarget, String> findAngleTargetName = {
  AngleTarget.acute: '锐角',
  AngleTarget.right: '直角',
  AngleTarget.obtuse: '钝角',
};

List<FindAngleItem> parseFindAngleItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <FindAngleItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'find_angle') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 find_angle');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final target = _targetByName[e['target']];
    if (target == null) {
      throw FormatException('$id：target 须为 acute/right/obtuse');
    }
    final tolRaw = e['toleranceDeg'];
    if (tolRaw != null && (tolRaw is! num || tolRaw < 0 || tolRaw > 10)) {
      throw FormatException('$id：toleranceDeg 须在 0 到 10 之间');
    }
    final tol = (tolRaw as num?)?.toDouble() ?? findAngleDefaultToleranceDeg;
    final rawCorners = e['corners'];
    if (rawCorners is! List || rawCorners.length < 2) {
      throw FormatException('$id：corners 至少 2 个');
    }
    final corners = <FindAngleCorner>[];
    final cornerIds = <String>{};
    for (final c in rawCorners) {
      if (c is! Map<String, dynamic>) {
        throw FormatException('$id：每个 corner 必须是对象');
      }
      final cid = c['id'];
      final label = c['label'];
      final deg = c['degrees'];
      if (cid is! String || label is! String || deg is! num) {
        throw FormatException('$id：corner 须含 id、label 字符串与 degrees 数字');
      }
      if (deg <= 0 || deg >= 180) {
        throw FormatException('$id：degrees 须在 0 到 180 之间（本册只认锐角、直角、钝角）');
      }
      if (!cornerIds.add(cid)) throw FormatException('$id：corner id 重复');
      corners.add(
        FindAngleCorner(id: cid, label: label, degrees: deg.toDouble()),
      );
    }
    final item = FindAngleItem(
      id: id,
      knowledgePointId: kp,
      prompt: prompt,
      target: target,
      corners: corners,
      toleranceDeg: tol,
      hint: e['hint'] as String?,
    );
    if (item.answerIds.isEmpty) {
      throw FormatException('$id：没有符合题目要求的角，题目无解');
    }
    items.add(item);
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

int parseFindAngleGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return findAngleDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
