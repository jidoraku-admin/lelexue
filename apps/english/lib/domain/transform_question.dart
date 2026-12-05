import 'dart:convert';

/// 句型转换题（WBS 9.5，英语-40）：从题库 JSON 解析出的题目。
/// 文本型：[accepted] 非空；排序型：[tokens] 与 [order] 非空。
class TransformQuestion {
  const TransformQuestion({
    required this.id,
    required this.stem,
    required this.level,
    required this.explanation,
    this.accepted,
    this.tokens,
    this.order,
  });

  final String id;
  final String stem;
  final int level;
  final String explanation;
  final List<String>? accepted;

  /// 排序型词块 (id, 显示文字)，保持题库中的展示顺序。
  final List<(String, String)>? tokens;
  final List<String>? order;

  bool get isSequence => tokens != null;
}

/// 解析 assets/data/question_bank/unitN_transform.json。结构不合格的题目直接跳过。
List<TransformQuestion> parseTransformBank(String source) {
  final root = jsonDecode(source) as Map<String, dynamic>;
  final result = <TransformQuestion>[];
  for (final raw in (root['questions'] as List? ?? const [])) {
    if (raw is! Map<String, dynamic>) continue;
    if (raw['itemType'] != 'transform') continue;
    final stem = raw['stem'];
    final answer = raw['answer'];
    final level = raw['level'];
    final id = raw['id'];
    if (stem is! Map || answer is! Map || level is! int || id is! String) {
      continue;
    }
    final text = stem['text'];
    if (text is! String) continue;
    final explanation =
        ((raw['explanation'] as Map?)?['text'] as String?) ?? '';
    final kind = answer['kind'];
    if (kind == 'text') {
      final acc = answer['accepted'];
      if (acc is! List || acc.isEmpty || acc.any((a) => a is! String)) continue;
      result.add(
        TransformQuestion(
          id: id,
          stem: text,
          level: level,
          explanation: explanation,
          accepted: List<String>.from(acc),
        ),
      );
    } else if (kind == 'sequence') {
      final ord = answer['order'];
      final opts = raw['options'];
      if (ord is! List || ord.isEmpty || opts is! List) continue;
      final tokens = <(String, String)>[];
      for (final o in opts) {
        if (o is Map && o['id'] is String && o['text'] is String) {
          tokens.add((o['id'] as String, o['text'] as String));
        }
      }
      if (tokens.length != opts.length || tokens.length != ord.length) continue;
      final ids = tokens.map((t) => t.$1).toSet();
      if (ord.any((o) => o is! String || !ids.contains(o))) continue;
      result.add(
        TransformQuestion(
          id: id,
          stem: text,
          level: level,
          explanation: explanation,
          tokens: tokens,
          order: List<String>.from(ord),
        ),
      );
    }
  }
  return result;
}
