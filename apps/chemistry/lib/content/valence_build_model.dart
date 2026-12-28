import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// 化合价积木（课题3 物质组成的表示）：一种正价元素加一种负价元素，
/// 学生调两边的原子个数，让正负总数相等且为最小整数比，再读出化学式。
String get valenceBuildAssetPath =>
    chemistryAssetPath('data/chemistry_valence_build.json');

class ValenceAtom {
  const ValenceAtom(this.sym, this.name, this.v);
  final String sym;
  final String name;

  /// 化合价的绝对值（正价元素是它的正价，负价元素是它的负价的绝对值）。
  final int v;
}

class ValenceItem {
  const ValenceItem({
    required this.id,
    required this.pos,
    required this.neg,
    required this.formula,
    required this.name,
    required this.why,
  });
  final String id;
  final ValenceAtom pos;
  final ValenceAtom neg;
  final String formula;
  final String name;
  final String why;

  /// 平衡且为最小整数比时，正价元素的原子数（负价元素的原子数同理）。
  int get posCount => neg.v ~/ _gcd(pos.v, neg.v);
  int get negCount => pos.v ~/ _gcd(pos.v, neg.v);
}

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

class ValenceLevel {
  const ValenceLevel({
    required this.title,
    required this.knowledgePointId,
    required this.level,
    required this.explain,
    required this.items,
  });
  final String title;
  final String knowledgePointId;
  final int level;
  final String explain;
  final List<ValenceItem> items;
}

ValenceAtom _atom(Object? o) {
  final m = o as Map;
  final v = m['v'];
  if (m['sym'] is! String || m['name'] is! String || v is! int || v < 1) {
    throw const FormatException('化合价积木：元素字段不合法');
  }
  return ValenceAtom(m['sym'] as String, m['name'] as String, v);
}

ValenceLevel parseValenceLevel(String source) {
  final m = jsonDecode(source) as Map;
  final raw = m['items'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('化合价积木：items 不能为空');
  }
  final ids = <String>{};
  final items = <ValenceItem>[];
  for (final r in raw) {
    final it = r as Map;
    final id = it['id'];
    if (id is! String || !ids.add(id)) {
      throw FormatException('化合价积木：id 缺失或重复 $id');
    }
    final item = ValenceItem(
      id: id,
      pos: _atom(it['pos']),
      neg: _atom(it['neg']),
      formula: it['formula'] as String,
      name: it['name'] as String,
      why: it['why'] as String,
    );
    items.add(item);
  }
  return ValenceLevel(
    title: m['title'] as String,
    knowledgePointId: m['knowledgePointId'] as String,
    level: m['level'] as int,
    explain: m['explain'] as String,
    items: items,
  );
}

Future<ValenceLevel> loadValenceLevel(AssetBundle bundle) async =>
    parseValenceLevel(await bundle.loadString(valenceBuildAssetPath));
