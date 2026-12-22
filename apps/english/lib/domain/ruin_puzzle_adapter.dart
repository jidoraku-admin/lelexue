import 'ruin_puzzle_round.dart';

/// 拼修复（R7，决定 0082）：从 ruin_puzzle.json 的 `units[<unitKey>].passages` 取段落，
/// 代码里不写死任何课的内容。字段：passages[].{id, title, chunks[]（按正确顺序，3–8 块）, zh}。
/// 缺单元时返回空；碎片数不在 3–8 或有空碎片的段落跳过。
List<RuinPassage> ruinPassagesFromJson(
  Map<String, dynamic> json,
  String unitKey,
) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return const [];
  final out = <RuinPassage>[];
  final seen = <String>{};
  for (final raw in (u['passages'] as List? ?? const [])) {
    final m = raw as Map;
    final id = m['id'] as String?;
    final chunks = [
      for (final c in (m['chunks'] as List? ?? const []))
        if (c is String) c.trim(),
    ];
    if (id == null || id.isEmpty || !seen.add(id)) continue;
    if (chunks.length < 3 || chunks.length > 8) continue;
    if (chunks.any((c) => c.isEmpty)) continue;
    out.add(
      RuinPassage(
        id: id,
        title: m['title'] as String? ?? '',
        chunks: chunks,
        zh: m['zh'] as String? ?? '',
      ),
    );
  }
  return out;
}
