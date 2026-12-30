// 从 assets/pep/g3a/data/math-g3-unit01-items.json 读取第 1 单元题目（#3，S-13-c）。
// 数据为共通题目契约 v1 结构（字段映射见 apps/math/docs/ch01-question-mapping.md）。
// 只做结构与格式校验，不改写题干和答案；数据内容的正确性由数学复核负责。
// 对外仍是 Unit01Item：id 取 knowledgePoints[0]（k00N），game 取 itemType 去掉 `math.` 前缀。
import 'dart:convert';

import 'judge.dart';

/// 本单元允许的玩法（与 itemType 去掉 `math.` 前缀一致）。
const Set<String> unit01Games = {'match_viewpoint', 'observe_choice'};

const String _itemTypePrefix = 'math.';

/// 数字输入/填空题的 itemType（MA-94）。
const String _fillItemType = 'math.apply_fill';

/// 解析数据文件的全文。格式不合法时抛出 [FormatException]。
List<Unit01Item> parseUnit01Items(String source, {Set<String>? allowedGames}) {
  final games = allowedGames ?? unit01Games;
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('根节点必须是对象');
  }
  final raw = decoded['items'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('items 必须是非空数组');
  }

  final items = <Unit01Item>[];
  final seenIds = <String>{};
  for (final entry in raw) {
    if (entry is! Map<String, dynamic>) {
      throw const FormatException('每个 item 必须是对象');
    }
    final itemType = _requireString(entry, 'itemType');
    final kps = _requireStrings(entry, 'knowledgePoints');
    if (kps.isEmpty) {
      throw const FormatException('knowledgePoints 不能为空');
    }
    final id = kps.first;
    final stem = _requireMap(entry, 'stem');
    final prompt = _requireString(stem, 'text');
    final imageAsset = _optionalString(stem, 'image');
    final answerSpec = _requireMap(entry, 'answer');
    final isFill = itemType == _fillItemType;
    // 填空题（MA-94）：answer.kind=fill，answer.values 每空一项，没有 options。
    final List<String> options;
    final List<String>? blanks;
    var index = 0;
    if (isFill) {
      if (answerSpec['kind'] != 'fill') {
        throw FormatException('填空题 answer.kind 必须是 fill：$id');
      }
      if (entry.containsKey('options')) {
        throw FormatException('填空题不能有 options：$id');
      }
      blanks = _requireStrings(answerSpec, 'values');
      if (blanks.isEmpty) {
        throw FormatException('answer.values 不能为空：$id');
      }
      options = const [];
    } else {
      blanks = null;
      options = _requireList(entry, 'options')
          .map(
            (o) => o is Map<String, dynamic>
                ? _requireString(o, 'text')
                : throw const FormatException('选项必须是对象'),
          )
          .toList();
      if (answerSpec['kind'] != 'choice') {
        throw FormatException('answer.kind 必须是 choice：$id');
      }
      final raw = answerSpec['index'];
      if (raw is! int || raw < 0 || raw >= options.length) {
        throw FormatException('answer.index 超出选项范围：$id');
      }
      index = raw;
    }
    final params = entry['params'];
    final hint = params is Map<String, dynamic>
        ? _optionalString(params, 'hint')
        : null;

    final expl = entry['explanation'];
    final explanation = expl is Map<String, dynamic>
        ? _optionalString(expl, 'text')
        : null;

    if (!isValidKnowledgePointId(id)) {
      throw FormatException('knowledgePointId 不合法：$id');
    }
    // 同一知识点可有多道题（MA-07-e：每点不少于 5 题）；有题目 id 时按题目 id 判重，没有时按知识点判重。
    final itemId = entry['id'];
    if (!seenIds.add(itemId is String && itemId.isNotEmpty ? itemId : id)) {
      throw FormatException('id 重复：$id');
    }
    if (!itemType.startsWith(_itemTypePrefix) ||
        !games.contains(itemType.substring(_itemTypePrefix.length))) {
      throw FormatException('未知题型 $itemType（$id）');
    }
    if (!isFill &&
        (options.length < 2 || options.toSet().length != options.length)) {
      throw FormatException('选项必须至少两项且互不相同：$id');
    }

    final answer = isFill ? blanks!.join('、') : options[index];
    items.add(
      Unit01Item(
        id: id,
        game: itemType.substring(_itemTypePrefix.length),
        prompt: prompt,
        answer: answer,
        distractors: [
          for (var i = 0; i < options.length; i++)
            if (i != index) options[i],
        ],
        blanks: blanks,
        sourceId: entry['id'] is String ? entry['id'] as String : null,
        seq: isFill ? null : items.length,
        hint: hint,
        explanation: explanation,
        imageAsset: imageAsset,
      ),
    );
  }
  return items;
}

String _requireString(Map<String, dynamic> entry, String key) {
  final value = entry[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('字段 $key 必须是非空字符串');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> entry, String key) {
  final value = entry[key];
  if (value == null) return null;
  if (value is! String || value.isEmpty) {
    throw FormatException('字段 $key 必须是非空字符串（如有）');
  }
  return value;
}

Map<String, dynamic> _requireMap(Map<String, dynamic> entry, String key) {
  final value = entry[key];
  if (value is! Map<String, dynamic>) {
    throw FormatException('字段 $key 必须是对象');
  }
  return value;
}

List<dynamic> _requireList(Map<String, dynamic> entry, String key) {
  final value = entry[key];
  if (value is! List) {
    throw FormatException('字段 $key 必须是数组');
  }
  return value;
}

List<String> _requireStrings(Map<String, dynamic> entry, String key) {
  final value = entry[key];
  if (value is! List || value.any((e) => e is! String || e.isEmpty)) {
    throw FormatException('字段 $key 必须是非空字符串数组');
  }
  return value.cast<String>();
}
