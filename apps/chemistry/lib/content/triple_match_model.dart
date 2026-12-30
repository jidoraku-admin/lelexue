import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// C-IN-82 三合一消除的数据与判定（纯 Dart）。元素名称、符号、图三张同组才消。
String get tripleMatchAssetPath =>
    chemistryAssetPath('data/chemistry_triple_match.json');

enum TripleKind { name, symbol, picture }

class TripleGroup {
  const TripleGroup({
    required this.id,
    required this.name,
    required this.symbol,
    required this.picture,
    required this.reason,
  });
  final String id;
  final String name;
  final String symbol;

  /// 「图」卡上显示的画面（一个图形字符）。
  final String picture;

  /// 消除时显示的一句「为什么能消」。
  final String reason;
}

class TripleCard {
  const TripleCard({
    required this.id,
    required this.groupId,
    required this.kind,
    required this.label,
    this.alt = '',
  });
  final String id;
  final String groupId;
  final TripleKind kind;
  final String label;

  /// 图卡的无障碍读法（物质名），不读 emoji。
  final String alt;
}

class TripleLevel {
  const TripleLevel({
    required this.id,
    required this.knowledgePointId,
    required this.level,
    required this.title,
    required this.groups,
    required this.explain,
    this.twinOnly = false,
  });

  /// 只作「答错回到学习后换一关」用的备用关（C-IN-284）：不进课里的入口，学生不会多出一个要玩的关。
  final bool twinOnly;

  final String id;
  final String knowledgePointId;
  final int level;
  final String title;
  final List<TripleGroup> groups;
  final String explain;

  /// 每组 3 张，id 为 `<组 id>-name|symbol|picture`，顺序固定（页面再交错排列）。
  List<TripleCard> get cards => [
    for (final g in groups) ...[
      TripleCard(
        id: '${g.id}-name',
        groupId: g.id,
        kind: TripleKind.name,
        label: g.name,
      ),
      TripleCard(
        id: '${g.id}-symbol',
        groupId: g.id,
        kind: TripleKind.symbol,
        label: g.symbol,
      ),
      TripleCard(
        id: '${g.id}-picture',
        groupId: g.id,
        kind: TripleKind.picture,
        label: g.picture,
        alt: g.name,
      ),
    ],
  ];
}

class TripleJudge {
  const TripleJudge.cleared(this.group) : cleared = true, wrongNote = '';
  const TripleJudge.rejected(this.wrongNote) : cleared = false, group = null;
  final bool cleared;
  final TripleGroup? group;

  /// 不能消时说明原因（图块弹回，不扣分）。
  final String wrongNote;
}

/// 判定三张已选卡：同组且名称、符号、图各一张才消；否则给出原因。
TripleJudge judgeTriple(TripleLevel level, List<TripleCard> picked) {
  if (picked.length != 3) return const TripleJudge.rejected('要凑够三张才能消。');
  final gids = {for (final c in picked) c.groupId};
  final kinds = {for (final c in picked) c.kind};
  TripleGroup g(String id) => level.groups.firstWhere((x) => x.id == id);
  if (gids.length == 1 && kinds.length == 3) {
    return TripleJudge.cleared(g(picked.first.groupId));
  }
  if (gids.length == 3) {
    // C-IN-200：说明按本关内容措辞，非元素题不再写「元素」。
    final what = level.title.contains('元素') ? '元素' : '组';
    return TripleJudge.rejected('这三张来自三个不同的$what，换一张试试。');
  }
  // 恰有两张同组：指出多出来的那张属于谁。
  final counts = <String, int>{};
  for (final c in picked) {
    counts[c.groupId] = (counts[c.groupId] ?? 0) + 1;
  }
  final odd = picked.firstWhere((c) => counts[c.groupId] == 1);
  final main = counts.entries.firstWhere((e) => e.value == 2).key;
  return TripleJudge.rejected(
    '${odd.label} 属于${g(odd.groupId).name}，和${g(main).name}不是一组。',
  );
}

List<TripleLevel> parseTripleLevels(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('三合一数据不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['levels'] is! List) {
    throw const FormatException('三合一数据缺少 levels');
  }
  final ids = <String>{};
  final out = <TripleLevel>[];
  for (final r in root['levels'] as List) {
    if (r is! Map) throw const FormatException('关卡项须为对象');
    final id = _str(r, 'id');
    if (!ids.add(id)) throw FormatException('关卡 id 重复：$id');
    final gl = r['groups'];
    if (gl is! List || gl.length < 3) throw FormatException('$id 至少 3 组');
    final gids = <String>{};
    final groups = <TripleGroup>[];
    for (final g in gl) {
      if (g is! Map) throw FormatException('$id 组项须为对象');
      final gid = _str(g, 'id');
      if (!gids.add(gid)) throw FormatException('$id 组 id 重复：$gid');
      groups.add(
        TripleGroup(
          id: gid,
          name: _str(g, 'name'),
          symbol: _str(g, 'symbol'),
          picture: _str(g, 'picture'),
          reason: _str(g, 'reason'),
        ),
      );
    }
    out.add(
      TripleLevel(
        id: id,
        knowledgePointId: _str(r, 'knowledgePointId'),
        level: (r['level'] as num?)?.toInt() ?? 1,
        title: _str(r, 'title'),
        groups: groups,
        explain: _str(r, 'explain'),
        twinOnly: r['twinOnly'] == true,
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('三合一数据为空');
  return out;
}

String _str(Map m, String k) {
  final v = m[k];
  if (v is! String || v.trim().isEmpty) throw FormatException('缺少字段 $k');
  return v;
}

Future<List<TripleLevel>> loadTripleLevels(AssetBundle bundle) async =>
    parseTripleLevels(await bundle.loadString(tripleMatchAssetPath));
