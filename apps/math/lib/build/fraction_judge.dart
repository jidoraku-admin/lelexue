// 第 6 单元 B5「分块拼分数」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B5）。
// 部件：同一整体平均分成 N 份后的「份块」（同分母，N 取 2–8）；按所摆份数判定。
import 'dart:convert';

const int fractionMinParts = 2;
const int fractionMaxParts = 8;

/// exact：摆出恰好 [FractionItem.count] 份；greater：摆出的份数比 [FractionItem.count] 份多。
enum FractionMode { exact, greater }

class FractionItem {
  const FractionItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.parts,
    required this.mode,
    required this.count,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;

  /// 整体平均分成的份数 N（分母）。
  final int parts;
  final FractionMode mode;

  /// exact 为目标份数；greater 为比较基准份数（如比 1/2 大，N=4 时基准为 2）。
  final int count;
  final String? hint;
}

class FractionResult {
  const FractionResult({required this.correct, required this.placed});
  final bool correct;

  /// 学生当前摆出的份数；只用于提示，不显示目标。
  final int placed;
}

/// [placed] 为学生摆出的份块数。超过整体份数判错；空盘判错。
FractionResult judgeFraction(FractionItem item, int placed) {
  final legal = placed > 0 && placed <= item.parts;
  final ok = switch (item.mode) {
    FractionMode.exact => placed == item.count,
    FractionMode.greater => placed > item.count,
  };
  return FractionResult(correct: legal && ok, placed: placed);
}

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');

/// 解析 math-g3-unit06-build-items.json。格式不合法抛 [FormatException]。
List<FractionItem> parseFractionItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <FractionItem>[];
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
    if (e['itemType'] != 'math.build' || e['variant'] != 'B5') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 B5');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!_kpPattern.hasMatch(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    final parts = e['parts'];
    if (parts is! int || parts < fractionMinParts || parts > fractionMaxParts) {
      throw FormatException(
        '$id：parts 须为 $fractionMinParts–$fractionMaxParts 的整数',
      );
    }
    final mode = switch (e['mode']) {
      'exact' => FractionMode.exact,
      'greater' => FractionMode.greater,
      _ => throw FormatException('$id：mode 须为 exact 或 greater'),
    };
    final count = e['count'];
    if (count is! int || count < 1 || count > parts) {
      throw FormatException('$id：count 须为 1 到 parts 的整数');
    }
    // greater 须至少存在一种正确摆法（基准份数 < 总份数）。
    if (mode == FractionMode.greater && count >= parts) {
      throw FormatException('$id：greater 的基准份数须小于 parts');
    }
    items.add(
      FractionItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        parts: parts,
        mode: mode,
        count: count,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}
