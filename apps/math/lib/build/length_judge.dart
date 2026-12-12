// 第 3 单元 B4「条块搭长度」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B4）。
// 部件：1 毫米条、1 厘米条、1 分米条（可重复）；单行最多 10 格，judge 按总长（毫米）相等判定。
// 不给换算结果；答错只提示「长了」「短了」，不显示摆法。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';

const int lengthSlots = 10;
const int lengthCopies = 4;
const String lengthKind = 'bar';

/// 条块种类 → 毫米数。
const Map<String, int> lengthBarMm = {'mm': 1, 'cm': 10, 'dm': 100};
const Map<String, String> lengthBarLabel = {
  'mm': '1 毫米条',
  'cm': '1 厘米条',
  'dm': '1 分米条',
};

String lengthSlotId(int i) => 's$i';
String lengthPartId(String bar, int copy) => '$bar-$copy';
String lengthBarOf(String partId) => partId.substring(0, partId.indexOf('-'));

class LengthItem {
  const LengthItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.targetMm,
    this.only,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;

  /// 目标总长（毫米）。
  final int targetMm;

  /// 只许用这一种条（如「用厘米条拼出 1 分米」）；为空则不限。
  final String? only;
  final String? hint;
}

int totalMmOf(Placements p) =>
    p.values.fold(0, (a, id) => a + lengthBarMm[lengthBarOf(id)]!);

bool _usesOther(LengthItem item, Placements p) =>
    item.only != null &&
    p.values.any((id) => lengthBarOf(id) != item.only);

/// 判定：总长相等，且（若有限制）只用指定的条；允许多种拼法。
JudgeResult judgeLength(LengthItem item, Placements p) {
  return JudgeResult(
    correct: !_usesOther(item, p) && totalMmOf(p) == item.targetMm,
  );
}

/// 答错提示：只说长了/短了/用错了条，不给数字。
String lengthFeedback(LengthItem item, Placements p) {
  if (_usesOther(item, p)) return '这一题只能用${lengthBarLabel[item.only]}哦。';
  final t = totalMmOf(p);
  if (t == 0) return '先放几根条块试试吧。';
  return t > item.targetMm ? '拼得有点长了，再调一调。' : '拼得有点短了，再调一调。';
}

DragBuildConfig lengthConfigFor(
  LengthItem item, {
  required AnswerReporter onAnswer,
  BuildResultReporter? onResult,
}) {
  var seed = 11;
  for (final c in item.id.codeUnits) {
    seed = (seed * 31 + c) & 0x7fffffff;
  }
  return DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: item.id,
    layout: BuildLayout.grid,
    slots: [
      for (var i = 0; i < lengthSlots; i++)
        DragSlot(
          id: lengthSlotId(i),
          acceptsKind: const {lengthKind},
          row: 0,
          col: i,
        ),
    ],
    parts: [
      for (final bar in lengthBarMm.keys)
        for (var k = 0; k < lengthCopies; k++)
          DragPart(
            id: lengthPartId(bar, k),
            kind: lengthKind,
            label: lengthBarLabel[bar]!,
            reusable: true,
          ),
    ],
    judge: (p) => judgeLength(item, p),
    shuffleSeed: seed,
  );
}

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');

int _minBars(int mm) => mm ~/ 100 + (mm % 100) ~/ 10 + mm % 10;

/// 解析 math-g3-unit03-build-items.json。格式不合法抛 [FormatException]。
List<LengthItem> parseLengthItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <LengthItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'B4') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 B4');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!_kpPattern.hasMatch(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final target = e['targetMm'];
    if (target is! int || target <= 0) {
      throw FormatException('$id：targetMm 须为正整数');
    }
    final only = e['only'];
    if (only != null && (only is! String || !lengthBarMm.containsKey(only))) {
      throw FormatException('$id：only 须为 mm、cm、dm 之一');
    }
    if (only is String) {
      final unit = lengthBarMm[only]!;
      if (target % unit != 0 || target ~/ unit > lengthSlots) {
        throw FormatException('$id：目标长度无法用 $only 在 $lengthSlots 格内拼出');
      }
    } else if (_minBars(target) > lengthSlots) {
      throw FormatException('$id：目标长度超过 $lengthSlots 格');
    }
    items.add(
      LengthItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        targetMm: target,
        only: only as String?,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
