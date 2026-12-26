import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// C-IN-82 倒水分类的数据与判定（纯 Dart）。一类一瓶，倒错瓶时瓶里变浑并说明原因。
String get pourSortAssetPath =>
    chemistryAssetPath('data/chemistry_pour_sort.json');

/// 第四～七单元补充关卡（C-IN-111～113）：与主文件同格式，缺失时忽略。
String get pourSortExtraAssetPath =>
    chemistryAssetPath('data/chemistry_pour_sort_u4_7.json');

class PourBottle {
  const PourBottle({required this.id, required this.name});
  final String id;
  final String name;
}

class PourItem {
  const PourItem({
    required this.id,
    required this.label,
    required this.bottleId,
    required this.why,
  });
  final String id;
  final String label;
  final String bottleId;
  final String why;
}

class PourLevel {
  const PourLevel({
    required this.id,
    required this.knowledgePointId,
    required this.level,
    required this.title,
    required this.explain,
    required this.bottles,
    required this.items,
  });
  final String id;
  final String knowledgePointId;
  final int level;
  final String title;
  final String explain;
  final List<PourBottle> bottles;
  final List<PourItem> items;

  PourBottle bottle(String id) => bottles.firstWhere((b) => b.id == id);
  int countIn(String bottleId) =>
      items.where((i) => i.bottleId == bottleId).length;
}

class PourJudge {
  const PourJudge({required this.ok, required this.note});
  final bool ok;
  final String note;
}

/// 判定把物品倒进某瓶：对则说明理由；错则说明它真正属于哪一类。
PourJudge judgePour(PourLevel level, PourItem item, String bottleId) {
  if (item.bottleId == bottleId) return PourJudge(ok: true, note: item.why);
  final right = level.bottle(item.bottleId).name;
  final chosen = level.bottle(bottleId).name;
  return PourJudge(
    ok: false,
    note: '「${item.label}」不该放进「$chosen」瓶，瓶里变浑了。${item.why}它应该放进「$right」瓶。',
  );
}

List<PourLevel> parsePourLevels(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('倒水分类数据不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['levels'] is! List) {
    throw const FormatException('倒水分类数据缺少 levels');
  }
  final ids = <String>{};
  final out = <PourLevel>[];
  for (final r in root['levels'] as List) {
    if (r is! Map) throw const FormatException('关卡项须为对象');
    final id = _str(r, 'id');
    if (!ids.add(id)) throw FormatException('关卡 id 重复：$id');
    final bl = r['bottles'];
    final il = r['items'];
    if (bl is! List || bl.length < 2) throw FormatException('$id 至少 2 个瓶');
    if (il is! List || il.length < 4) throw FormatException('$id 至少 4 个物品');
    final bottles = <PourBottle>[];
    for (final b in bl) {
      if (b is! Map) throw FormatException('$id 瓶项须为对象');
      bottles.add(PourBottle(id: _str(b, 'id'), name: _str(b, 'name')));
    }
    final bids = {for (final b in bottles) b.id};
    if (bids.length != bottles.length) throw FormatException('$id 瓶 id 重复');
    final iids = <String>{};
    final items = <PourItem>[];
    for (final i in il) {
      if (i is! Map) throw FormatException('$id 物品项须为对象');
      final iid = _str(i, 'id');
      if (!iids.add(iid)) throw FormatException('$id 物品 id 重复：$iid');
      final b = _str(i, 'bottle');
      if (!bids.contains(b)) throw FormatException('$id 物品 $iid 指向不存在的瓶');
      items.add(
        PourItem(
          id: iid,
          label: _str(i, 'label'),
          bottleId: b,
          why: _str(i, 'why'),
        ),
      );
    }
    for (final b in bottles) {
      if (!items.any((x) => x.bottleId == b.id)) {
        throw FormatException('$id 瓶 ${b.id} 没有物品');
      }
    }
    out.add(
      PourLevel(
        id: id,
        knowledgePointId: _str(r, 'knowledgePointId'),
        level: (r['level'] as num?)?.toInt() ?? 1,
        title: _str(r, 'title'),
        explain: _str(r, 'explain'),
        bottles: bottles,
        items: items,
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('倒水分类数据为空');
  return out;
}

String _str(Map m, String k) {
  final v = m[k];
  if (v is! String || v.trim().isEmpty) throw FormatException('缺少字段 $k');
  return v;
}

Future<List<PourLevel>> loadPourLevels(AssetBundle bundle) async {
  final main = parsePourLevels(await bundle.loadString(pourSortAssetPath));
  final ids = {for (final l in main) l.id};
  final out = [...main];
  // 各单元追加文件，缺失或损坏时忽略；按 id 去重。
  for (final path in [
    chemistryAssetPath('data/chemistry_pour_sort_u1_3.json'),
    chemistryAssetPath('data/chemistry_pour_sort_u1_3_u01.json'),
    chemistryAssetPath('data/chemistry_pour_sort_u1_3_u02.json'),
    chemistryAssetPath('data/chemistry_pour_sort_u1_3_u03.json'),
    pourSortExtraAssetPath,
  ]) {
    try {
      for (final l in parsePourLevels(await bundle.loadString(path))) {
        if (ids.add(l.id)) out.add(l);
      }
    } catch (_) {}
  }
  return out;
}
