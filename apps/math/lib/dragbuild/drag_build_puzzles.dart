// 方块搭建题目（设计稿 §三：A、B、D 各 5 题，C 后续）。
// MA-49-c：题目改为数据，放在 <版本>/<册>/build_puzzles.json，由目录加载；
// 代码不再写死版本、册别、单元与题目内容。每题至少存在一种合法摆法（测试中穷举验证）。
import 'dart:convert';

import '../catalog/math_catalog.dart';
import 'drag_build_math.dart';

/// 当前目录的搭建题（目录未装好会抛 [StateError]）。
List<BuildPuzzle> get buildPuzzles => MathCatalogRegistry.current.buildPuzzles;

/// 解析 build_puzzles.json；题目 id、知识点编号按 [kpPrefix] 与 unitNo 补全为
/// `<前缀>.uNN.<id>`、`<前缀>.uNN.<kp>`。格式不对时抛 [FormatException]。
List<BuildPuzzle> parseBuildPuzzles(String json, String kpPrefix) {
  final root = jsonDecode(json);
  if (root is! Map<String, dynamic>) {
    throw const FormatException('build_puzzles 根节点必须是对象');
  }
  final unitNo = root['unitNo'];
  final raw = root['puzzles'];
  if (unitNo is! int || raw is! List) {
    throw const FormatException('build_puzzles 缺少 unitNo 或 puzzles');
  }
  final base = '$kpPrefix.u${unitNo.toString().padLeft(2, '0')}';
  List<int> ints(Object? v, String what) {
    if (v is! List || v.any((e) => e is! int)) {
      throw FormatException('$what 必须是整数列表');
    }
    return [for (final e in v) e as int];
  }

  final seen = <String>{};
  final out = <BuildPuzzle>[];
  for (final p in raw) {
    if (p is! Map<String, dynamic>) {
      throw const FormatException('puzzle 必须是对象');
    }
    final id = p['id'];
    final kind = p['kind'];
    final level = p['level'];
    final kp = p['kp'];
    final prompt = p['prompt'];
    if (id is! String ||
        kind is! String ||
        level is! int ||
        kp is! String ||
        prompt is! String) {
      throw const FormatException('puzzle 缺少 id/kind/level/kp/prompt');
    }
    if (!seen.add(id)) throw FormatException('搭建题 id 重复：$id');
    if (level < 1 || level > 3) throw FormatException('$id 的 level 须为 1–3');
    final k = BuildKind.values.where((e) => e.name == kind);
    if (k.isEmpty) throw FormatException('$id 的 kind 未知：$kind');
    final top = p['topHeights'];
    final left = p['left'];
    final initial = p['initial'];
    out.add(
      BuildPuzzle(
        id: '$base.$id',
        kind: k.first,
        level: level,
        knowledgePointId: '$base.$kp',
        prompt: prompt,
        front: ints(p['front'], '$id.front'),
        top: top == null ? null : topView(ints(top, '$id.topHeights')),
        left: left == null ? null : ints(left, '$id.left'),
        initial: initial == null ? null : ints(initial, '$id.initial'),
        hint: p['hint'] as String?,
      ),
    );
  }
  return List.unmodifiable(out);
}
