// 第 3 单元 B4「条块搭长度」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B4）。
// 部件：1 毫米条、1 厘米条、1 分米条（可重复）；单行最多 10 个槽位；按总长度（毫米）相等判定，不给换算结果。
import 'dart:convert';

/// 条块种类对应的毫米数。
const Map<String, int> lengthUnitMm = {'mm': 1, 'cm': 10, 'dm': 100};

/// 单行槽位上限（设计稿 §四：≤10）。
const int lengthMaxSlots = 10;

class LengthItem {
  const LengthItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.targetMm,
    required this.allowedUnits,
    this.hint,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;
  final int targetMm;

  /// 本题可用的条块种类（mm / cm / dm 的子集）。
  final List<String> allowedUnits;
  final String? hint;
}

class LengthResult {
  const LengthResult({required this.correct, required this.totalMm});
  final bool correct;

  /// 学生当前拼出的总长度（毫米）；只用于「太长/太短」方向提示，不显示目标值。
  final int totalMm;
}

/// [parts] 为学生摆出的条块种类。出现题目不允许的种类、或超过槽位上限，一律判错。
LengthResult judgeLength(LengthItem item, List<String> parts) {
  var total = 0;
  var legal = parts.length <= lengthMaxSlots;
  for (final p in parts) {
    final mm = lengthUnitMm[p];
    if (mm == null || !item.allowedUnits.contains(p)) {
      legal = false;
      continue;
    }
    total += mm;
  }
  return LengthResult(
    correct: legal && parts.isNotEmpty && total == item.targetMm,
    totalMm: total,
  );
}

final RegExp _kpPattern = RegExp(r'^math\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$');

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
    final units = e['allowedUnits'];
    if (units is! List ||
        units.isEmpty ||
        units.any((u) => u is! String || !lengthUnitMm.containsKey(u))) {
      throw FormatException('$id：allowedUnits 须为 mm/cm/dm 的非空子集');
    }
    final allowed = units.cast<String>();
    if (!_reachable(target, allowed)) {
      throw FormatException('$id：在 $lengthMaxSlots 个槽位内无法拼出目标长度');
    }
    items.add(
      LengthItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        targetMm: target,
        allowedUnits: allowed,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

/// 目标是否能在槽位上限内用允许的条块拼出（贪心：先大后小，对 1/10/100 体系成立）。
bool _reachable(int target, List<String> allowed) {
  var rest = target;
  var count = 0;
  final sorted = allowed.toList()
    ..sort((a, b) => lengthUnitMm[b]!.compareTo(lengthUnitMm[a]!));
  for (final u in sorted) {
    final mm = lengthUnitMm[u]!;
    count += rest ~/ mm;
    rest %= mm;
  }
  return rest == 0 && count <= lengthMaxSlots;
}
