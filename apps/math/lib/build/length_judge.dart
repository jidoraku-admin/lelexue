// 第 3 单元 B4「条块搭长度」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B4）。
// 部件：1 毫米条、1 厘米条、1 分米条（可重复）；单行最多 10 个槽位；按总长度（毫米）相等判定，不给换算结果。
import 'dart:convert';

import '../catalog/kp_id.dart';

/// 条块种类对应的毫米数。
const Map<String, int> lengthUnitMm = {'mm': 1, 'cm': 10, 'dm': 100};

/// 单行槽位上限（设计稿 §四：≤10）。
const int lengthMaxSlots = 10;

/// 五种操作（MA-198，docs/product/math-three-games-redesign.md 第三节）。
enum LengthMode { measure, estimate, exchange, compare, limit }

class LengthItem {
  const LengthItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.targetMm,
    required this.allowedUnits,
    this.hint,
    this.mode = LengthMode.measure,
    this.objectName,
    this.objectIcon,
    this.estimateOptions = const [],
    this.optionAnswer,
    this.maxPieces,
    this.compareTargetMm,
    this.compareObjectName,
    this.compareObjectIcon,
  });

  final String id;
  final String knowledgePointId;
  final String prompt;
  final int targetMm;

  /// 本题可用的条块种类（mm / cm / dm 的子集）。
  final List<String> allowedUnits;
  final String? hint;

  final LengthMode mode;

  /// 要量的物品（名称与图标，原创插画用符号表示）；compare 题第二件见 compare*。
  final String? objectName;
  final String? objectIcon;

  /// estimate 题：三个估计选项；compare 题：「差多少」选项。[optionAnswer] 为正确项下标。
  final List<String> estimateOptions;
  final int? optionAnswer;

  /// limit 题（及 exchange 题）：最多可用块数。
  final int? maxPieces;

  /// compare 题：第二件物品的长度（毫米）与名称。
  final int? compareTargetMm;
  final String? compareObjectName;
  final String? compareObjectIcon;

  /// 最多块数；未限制时为槽位上限。
  int get pieceLimit => maxPieces ?? lengthMaxSlots;
}

class LengthResult {
  const LengthResult({
    required this.correct,
    required this.totalMm,
    this.overPieces = false,
  });
  final bool correct;

  /// 块数超过本题限制（limit 题）；此时长度可能是对的，只是块数用多了。
  final bool overPieces;

  /// 学生当前拼出的总长度（毫米）；只用于「太长/太短」方向提示，不显示目标值。
  final int totalMm;
}

/// [parts] 为学生摆出的条块种类。出现题目不允许的种类、或超过槽位上限，一律判错。
LengthResult judgeLength(
  LengthItem item,
  List<String> parts, {
  int? targetMm,
}) {
  var total = 0;
  var legal = parts.length <= lengthMaxSlots;
  final over = parts.length > item.pieceLimit;
  if (over) legal = false;
  for (final p in parts) {
    final mm = lengthUnitMm[p];
    if (mm == null || !item.allowedUnits.contains(p)) {
      legal = false;
      continue;
    }
    total += mm;
  }
  return LengthResult(
    correct: legal && parts.isNotEmpty && total == (targetMm ?? item.targetMm),
    totalMm: total,
    overPieces: over,
  );
}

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
    if (!isValidKnowledgePointId(kp)) {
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
    final modeName = e['mode'] ?? 'measure';
    final mode = LengthMode.values.where((m) => m.name == modeName).firstOrNull;
    if (mode == null) throw FormatException('$id：mode 不认识：$modeName');
    final maxPieces = e['maxPieces'];
    if (maxPieces != null && (maxPieces is! int || maxPieces <= 0)) {
      throw FormatException('$id：maxPieces 须为正整数');
    }
    if (!_reachable(target, allowed, (maxPieces as int?) ?? lengthMaxSlots)) {
      throw FormatException('$id：在块数上限内无法拼出目标长度');
    }
    final object = e['object'];
    if (object != null && (object is! Map || object['name'] is! String)) {
      throw FormatException('$id：object 须含 name');
    }
    final options = e['estimateOptions'];
    if (options != null &&
        (options is! List || options.any((o) => o is! String))) {
      throw FormatException('$id：estimateOptions 须为字符串数组');
    }
    final optionAnswer = e['optionAnswer'];
    final optionList = (options as List?)?.cast<String>() ?? const <String>[];
    if (mode == LengthMode.estimate || mode == LengthMode.compare) {
      if (optionList.length != 3 ||
          optionAnswer is! int ||
          optionAnswer < 0 ||
          optionAnswer >= 3) {
        throw FormatException('$id：须有 3 个选项与有效的 optionAnswer');
      }
    }
    if (mode != LengthMode.exchange && mode != LengthMode.measure &&
        object == null) {
      throw FormatException('$id：该题型须有 object');
    }
    if (mode == LengthMode.limit && maxPieces == null) {
      throw FormatException('$id：limit 题须有 maxPieces');
    }
    int? compareTarget;
    Map? compare;
    if (mode == LengthMode.compare) {
      compare = e['compareObject'] as Map?;
      final ct = e['compareTarget'];
      if (ct is! int || ct <= 0 || ct == target || compare == null ||
          compare['name'] is! String) {
        throw FormatException('$id：compare 题须有不等于 targetMm 的 compareTarget 与 compareObject');
      }
      if (!_reachable(ct, allowed, lengthMaxSlots)) {
        throw FormatException('$id：compareTarget 无法在槽位内拼出');
      }
      compareTarget = ct;
    }
    if (mode == LengthMode.exchange &&
        !(allowed.contains('cm') && allowed.contains('dm') && maxPieces == 1)) {
      throw FormatException('$id：exchange 题须允许 cm 与 dm，且 maxPieces 为 1');
    }
    items.add(
      LengthItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        targetMm: target,
        allowedUnits: allowed,
        hint: e['hint'] as String?,
        mode: mode,
        objectName: (object as Map?)?['name'] as String?,
        objectIcon: object?['icon'] as String?,
        estimateOptions: optionList,
        optionAnswer: optionAnswer as int?,
        maxPieces: maxPieces,
        compareTargetMm: compareTarget,
        compareObjectName: compare?['name'] as String?,
        compareObjectIcon: compare?['icon'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  validateLengthSet(items);
  return items;
}

/// 一组题至少覆盖 4 种 mode（设计稿第三节数据校验）；不足 5 题的零散测试数据不检查。
void validateLengthSet(List<LengthItem> items) {
  if (items.length < 5) return;
  final kinds = {for (final i in items) i.mode};
  if (kinds.length < 4) {
    throw FormatException('一组题至少要有 4 种 mode，现在只有 ${kinds.length} 种');
  }
}

/// 目标是否能在槽位上限内用允许的条块拼出（贪心：先大后小，对 1/10/100 体系成立）。
bool _reachable(int target, List<String> allowed, int limit) {
  var rest = target;
  var count = 0;
  final sorted = allowed.toList()
    ..sort((a, b) => lengthUnitMm[b]!.compareTo(lengthUnitMm[a]!));
  for (final u in sorted) {
    final mm = lengthUnitMm[u]!;
    count += rest ~/ mm;
    rest %= mm;
  }
  return rest == 0 && count <= limit && count <= lengthMaxSlots;
}
