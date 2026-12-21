// CH-86 要求页 01：字卡拆字拼字的题目数据（契约 v1，itemType: chinese.char_build）。
// 代码里不写死任何字：新增一课只改 assets/tongbian/g3a/chinese-unitN-charbuild-items.json。

/// 一个部件块：[text] 为部件字，[slot] 为它在字格里的位置（l/r、t/b、o/i）。
class CharPart {
  const CharPart(this.text, this.slot);
  final String text;
  final String slot;
}

class CharBuildItem {
  const CharBuildItem({
    required this.id,
    required this.char,
    required this.parts,
    required this.layout,
    required this.reason,
    this.distractors = const [],
    this.audio,
    this.lesson,
    this.knowledgePoint,
  });

  final String id;
  final String char;
  final List<CharPart> parts;

  /// `left-right`、`top-bottom`、`outside-in`。
  final String layout;
  final String reason;
  final List<String> distractors;
  final String? audio;
  final int? lesson;
  final String? knowledgePoint;

  /// 槽位 id → 部件字。
  Map<String, String> get solution => {for (final p in parts) p.slot: p.text};
}

const charBuildLayouts = {'left-right', 'top-bottom', 'outside-in'};

const _layoutSlots = {
  'left-right': {'l', 'r'},
  'top-bottom': {'t', 'b'},
  'outside-in': {'o', 'i'},
};

T _need<T>(Map m, String key, String where) {
  final v = m[key];
  if (v is! T) throw FormatException('$where 缺少或类型不对：$key');
  return v;
}

/// 解析题文件（`{items: [...]}`）。字段缺失、布局或槽位不合法抛 [FormatException]。
List<CharBuildItem> parseCharBuildItems(Map<String, dynamic> json) {
  final raw = json['items'];
  if (raw is! List) throw const FormatException('缺少 items');
  final out = <CharBuildItem>[];
  final ids = <String>{};
  for (final e in raw) {
    if (e is! Map) throw const FormatException('items 里有非对象项');
    final id = _need<String>(e, 'id', 'item');
    if (!ids.add(id)) throw FormatException('题号重复：$id');
    final params = _need<Map>(e, 'params', id);
    final layout = _need<String>(params, 'layout', id);
    final slots = _layoutSlots[layout];
    if (slots == null) throw FormatException('$id 布局不认识：$layout');
    final parts = [
      for (final p in _need<List>(params, 'parts', id))
        CharPart(_need<String>(p as Map, 'text', id), _need<String>(p, 'slot', id)),
    ];
    if (parts.map((p) => p.slot).toSet().length != parts.length ||
        !parts.every((p) => slots.contains(p.slot)) ||
        parts.length != slots.length) {
      throw FormatException('$id 部件位置与布局 $layout 不符');
    }
    final kps = e['knowledgePoints'];
    out.add(
      CharBuildItem(
        id: id,
        char: _need<String>(params, 'char', id),
        parts: parts,
        layout: layout,
        reason: _need<String>(params, 'reason', id),
        distractors: [
          for (final d in (params['distractors'] as List? ?? const []))
            d as String,
        ],
        audio: params['audio'] as String?,
        lesson: params['lesson'] as int?,
        knowledgePoint: kps is List && kps.isNotEmpty ? kps.first as String : null,
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('items 为空');
  return out;
}
