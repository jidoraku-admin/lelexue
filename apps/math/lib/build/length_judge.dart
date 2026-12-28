// 第 3 单元 B4「条块搭长度」判定与题目模型（MA-13，#3；设计见 docs/product/math-dragbuild-design.md 的 B4）。
// 部件：1 毫米条、1 厘米条、1 分米条（可重复）；单行最多 10 个槽位；按总长度（毫米）相等判定，不给换算结果。
// MA-198「量具房」：同一课里各题换五种玩法 mode（measure 拼量 / estimate 先估后量 / exchange 换条 / compare 比长短 / limit 限块数），
// 全部判定都是毫米整数比较（docs/product/math-three-games-redesign.md 第三节）。
import 'dart:convert';

import '../catalog/kp_id.dart';

/// 条块种类对应的毫米数。
const Map<String, int> lengthUnitMm = {'mm': 1, 'cm': 10, 'dm': 100};

/// 单行槽位上限（设计稿 §四：≤10）。
const int lengthMaxSlots = 10;

/// 本题的玩法。
enum LengthMode { measure, estimate, exchange, compare, limit }

/// 要量的物品：名称与图标（原创插画用 emoji 表示，不搬教材插图）。
class LengthObject {
  const LengthObject({required this.name, this.icon = ''});
  final String name;
  final String icon;
}

/// 「比长短」里的另一件物品。
class LengthCompare {
  const LengthCompare({required this.name, required this.mm});
  final String name;
  final int mm;
}

class LengthItem {
  const LengthItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.targetMm,
    required this.allowedUnits,
    this.hint,
    this.mode = LengthMode.measure,
    this.object,
    this.estimateOptions = const [],
    this.estimateAnswer,
    this.maxPieces,
    this.compareTarget,
    this.exchange = const [],
    this.goalPieces = const [],
  });

  final String id;
  final String knowledgePointId;
  final String prompt;

  /// measure / estimate / limit / exchange：要拼出的总长；compare：第一件物品的长度。
  final int targetMm;

  /// 本题可用的条块种类（mm / cm / dm 的子集）。
  final List<String> allowedUnits;
  final String? hint;

  final LengthMode mode;

  /// 要量的物品（estimate 必有；measure、compare 可有）。
  final LengthObject? object;

  /// estimate：三个估计选项与答案下标。
  final List<String> estimateOptions;
  final int? estimateAnswer;

  /// limit：最多用几块。
  final int? maxPieces;

  /// compare：另一件物品；学生先拼两件，再点出更长的，最后拼出差。
  final LengthCompare? compareTarget;

  /// exchange：可用的换条规则，如 `mm>cm`（10 根 1 毫米条并成 1 根厘米条）、`dm>cm`（1 根分米条拆成 10 根厘米条）。
  final List<String> exchange;

  /// exchange：换完后板上应剩的条块（不计次序）。
  final List<String> goalPieces;

  /// 本题要画的最长长度（毫米），用来定比例尺。
  int get spanMm {
    final b = compareTarget?.mm ?? 0;
    return targetMm > b ? targetMm : b;
  }

  /// compare：第一件是不是更长。
  bool get longerIsFirst => targetMm > (compareTarget?.mm ?? 0);

  /// compare：两件差多少毫米。
  int get differenceMm => (targetMm - (compareTarget?.mm ?? 0)).abs();
}

class LengthResult {
  const LengthResult({
    required this.correct,
    required this.totalMm,
    this.overLimit = false,
  });
  final bool correct;

  /// 学生当前拼出的总长度（毫米）；只用于「太长/太短」方向提示，不显示目标值。
  final int totalMm;

  /// limit 题：长度对了但用的块数超过上限。
  final bool overLimit;
}

/// 通用判定：[parts] 的总长是否等于 [targetMm]（毫米整数比较）；
/// 出现不允许的种类、超过槽位上限一律判错；[maxPieces] 非空时块数不得超过。
LengthResult judgeTotal(
  List<String> parts,
  int targetMm,
  List<String> allowedUnits, {
  int? maxPieces,
}) {
  var total = 0;
  var legal = parts.length <= lengthMaxSlots;
  for (final p in parts) {
    final mm = lengthUnitMm[p];
    if (mm == null || !allowedUnits.contains(p)) {
      legal = false;
      continue;
    }
    total += mm;
  }
  final over = maxPieces != null && parts.length > maxPieces;
  return LengthResult(
    correct: legal && parts.isNotEmpty && total == targetMm && !over,
    totalMm: total,
    overLimit: over && legal && total == targetMm,
  );
}

/// [parts] 为学生摆出的条块种类。出现题目不允许的种类、或超过槽位上限，一律判错。
/// limit 题另外要求块数不超过 [LengthItem.maxPieces]。
LengthResult judgeLength(LengthItem item, List<String> parts) => judgeTotal(
  parts,
  item.targetMm,
  item.allowedUnits,
  maxPieces: item.mode == LengthMode.limit ? item.maxPieces : null,
);

/// 换条：规则 `a>b`。b 比 a 小＝拆（1 根 a 换 10 根 b）；b 比 a 大＝并（10 根 a 换 1 根 b）。
/// 做不到（材料不够、放不下）返回 null，不改原列表。
List<String>? applyExchange(List<String> parts, String rule) {
  final ends = rule.split('>');
  if (ends.length != 2) return null;
  final a = lengthUnitMm[ends[0]];
  final b = lengthUnitMm[ends[1]];
  if (a == null || b == null || a == b) return null;
  final out = List<String>.of(parts);
  if (a > b) {
    final n = a ~/ b;
    final i = out.indexOf(ends[0]);
    if (i < 0 || out.length - 1 + n > lengthMaxSlots) return null;
    out.removeAt(i);
    out.addAll(List.filled(n, ends[1]));
    return out;
  }
  final n = b ~/ a;
  if (out.where((u) => u == ends[0]).length < n) return null;
  for (var k = 0; k < n; k++) {
    out.remove(ends[0]);
  }
  out.add(ends[1]);
  return out;
}

/// 换条题判定：板上剩的条块（不计次序）与目标一致。
bool judgeExchange(LengthItem item, List<String> parts) {
  final a = List<String>.of(parts)..sort();
  final b = List<String>.of(item.goalPieces)..sort();
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 把毫米数说成「1 分米 7 厘米」这样的话。
String lengthText(int mm) {
  final dm = mm ~/ 100;
  final cm = (mm % 100) ~/ 10;
  final r = mm % 10;
  return [
    if (dm > 0) '$dm 分米',
    if (cm > 0) '$cm 厘米',
    if (r > 0) '$r 毫米',
  ].join(' ');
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
    final mode = _parseMode(id, e['mode']);
    final object = _parseObject(id, e['object']);
    var estimateOptions = const <String>[];
    int? estimateAnswer;
    int? maxPieces;
    LengthCompare? compare;
    var exchange = const <String>[];
    var goal = const <String>[];

    switch (mode) {
      case LengthMode.measure:
        if (!_reachable(target, allowed, lengthMaxSlots)) {
          throw FormatException('$id：在 $lengthMaxSlots 个槽位内无法拼出目标长度');
        }
      case LengthMode.estimate:
        if (object == null) {
          throw FormatException('$id：estimate 题须有 object');
        }
        final opts = e['estimateOptions'];
        if (opts is! List ||
            opts.length != 3 ||
            opts.any((o) => o is! String)) {
          throw FormatException('$id：estimateOptions 须为 3 个字符串');
        }
        estimateOptions = opts.cast<String>();
        if (estimateOptions.toSet().length != 3) {
          throw FormatException('$id：estimateOptions 不能重复');
        }
        final ans = e['estimateAnswer'];
        if (ans is! int || ans < 0 || ans > 2) {
          throw FormatException('$id：estimateAnswer 须为 0～2');
        }
        estimateAnswer = ans;
        if (!_reachable(target, allowed, lengthMaxSlots)) {
          throw FormatException('$id：在 $lengthMaxSlots 个槽位内无法拼出目标长度');
        }
      case LengthMode.limit:
        final mp = e['maxPieces'];
        if (mp is! int || mp <= 0 || mp > lengthMaxSlots) {
          throw FormatException('$id：maxPieces 须为 1～$lengthMaxSlots 的整数');
        }
        maxPieces = mp;
        if (!_reachable(target, allowed, mp)) {
          throw FormatException('$id：在 $mp 块内无法拼出目标长度');
        }
      case LengthMode.compare:
        final c = e['compareTarget'];
        if (c is! Map<String, dynamic> ||
            c['name'] is! String ||
            c['mm'] is! int ||
            (c['mm'] as int) <= 0) {
          throw FormatException('$id：compareTarget 须含 name 与正整数 mm');
        }
        compare = LengthCompare(name: c['name'] as String, mm: c['mm'] as int);
        if (compare.mm == target) {
          throw FormatException('$id：比长短两件物品不能一样长');
        }
        if (object == null) {
          throw FormatException('$id：compare 题须有 object（第一件）');
        }
        for (final mm in [compare.mm, target, (target - compare.mm).abs()]) {
          if (!_reachable(mm, allowed, lengthMaxSlots)) {
            throw FormatException('$id：$mm 毫米在 $lengthMaxSlots 个槽位内无法拼出');
          }
        }
      case LengthMode.exchange:
        final ex = e['exchange'];
        if (ex is! List || ex.isEmpty || ex.any((r) => r is! String)) {
          throw FormatException('$id：exchange 须为非空规则列表');
        }
        exchange = ex.cast<String>();
        for (final r in exchange) {
          final ends = r.split('>');
          final a = ends.length == 2 ? lengthUnitMm[ends[0]] : null;
          final b = ends.length == 2 ? lengthUnitMm[ends[1]] : null;
          if (a == null ||
              b == null ||
              (a > b ? a ~/ b : b ~/ a) != 10 ||
              (a > b ? a % b : b % a) != 0) {
            throw FormatException('$id：换条规则 $r 须是相邻单位 10 换 1');
          }
        }
        final gp = e['goalPieces'];
        if (gp is! List ||
            gp.isEmpty ||
            gp.any((u) => u is! String || !lengthUnitMm.containsKey(u))) {
          throw FormatException('$id：goalPieces 须为条块种类列表');
        }
        goal = gp.cast<String>();
        if (goal.length > lengthMaxSlots ||
            goal.fold<int>(0, (a, u) => a + lengthUnitMm[u]!) != target) {
          throw FormatException('$id：goalPieces 总长须等于 targetMm 且不超过槽位');
        }
        final start = List<String>.filled(0, '', growable: true);
        if (judgeExchange(
          LengthItem(
            id: id,
            knowledgePointId: kp,
            prompt: prompt,
            targetMm: target,
            allowedUnits: allowed,
            goalPieces: goal,
          ),
          start,
        )) {
          throw FormatException('$id：起始状态不能等于目标');
        }
        if (!_reachable(target, allowed, lengthMaxSlots)) {
          throw FormatException('$id：在 $lengthMaxSlots 个槽位内无法拼出目标长度');
        }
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
        object: object,
        estimateOptions: estimateOptions,
        estimateAnswer: estimateAnswer,
        maxPieces: maxPieces,
        compareTarget: compare,
        exchange: exchange,
        goalPieces: goal,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

LengthMode _parseMode(String id, Object? v) {
  if (v == null) return LengthMode.measure;
  for (final m in LengthMode.values) {
    if (m.name == v) return m;
  }
  throw FormatException(
    '$id：mode 须为 ${LengthMode.values.map((m) => m.name).join('/')}',
  );
}

LengthObject? _parseObject(String id, Object? v) {
  if (v == null) return null;
  if (v is! Map<String, dynamic> || v['name'] is! String) {
    throw FormatException('$id：object 须含 name');
  }
  return LengthObject(
    name: v['name'] as String,
    icon: (v['icon'] as String?) ?? '',
  );
}

/// 目标是否能在 [limit] 块内用允许的条块拼出（贪心：先大后小，对 1/10/100 体系成立）。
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
  return rest == 0 && count <= limit;
}

/// 一组题（同一课的前 [groupSize] 题）须覆盖至少 4 种玩法；返回缺少的说明，满足返回 null。
String? lengthModeCoverageProblem(List<LengthItem> group) {
  final modes = {for (final it in group) it.mode};
  if (modes.length >= 4) return null;
  return '一组 ${group.length} 题只有 ${modes.length} 种 mode（${modes.map((m) => m.name).join('、')}），须至少 4 种';
}
