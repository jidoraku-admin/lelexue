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

/// 「收集氧气」玩法动手之后的一道确认题：选项、正确的下标、提示和讲解。
class CollectCheck {
  const CollectCheck({
    required this.id,
    required this.question,
    required this.options,
    required this.answer,
    required this.hint,
    required this.why,
  });
  final String id;
  final String question;
  final List<String> options;
  final int answer;
  final String hint;
  final String why;
}

/// 配平玩法里的一种物质：化学式和它含有的各种原子个数。
class PourSpecies {
  const PourSpecies(this.formula, this.atoms);
  final String formula;
  final Map<String, int> atoms;
}

/// 配平玩法里的方程式（左右两边的物质，系数由学生自己调）。
class PourEquation {
  const PourEquation(this.left, this.right);
  final List<PourSpecies> left;
  final List<PourSpecies> right;
  List<PourSpecies> get all => [...left, ...right];
}

class PourItem {
  const PourItem({
    required this.id,
    required this.label,
    required this.bottleId,
    required this.why,
    this.eq,
    this.art = '',
    this.artFill = 0.5,
    this.artFlame = false,
  });
  final String id;
  final String label;
  final String bottleId;
  final String why;

  /// 只有 mode=balance 的关卡才有：要配平的方程式。
  final PourEquation? eq;

  /// 可选的仪器线图名（LabInstrument 的名字，如 gasJar、lamp）；空为只有文字。
  final String art;

  /// 线图里液体占的比例（0～1）和酒精灯是否点着。
  final double artFill;
  final bool artFlame;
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
    this.mode = '',
    this.checks = const [],
  });

  /// 空为倒水分类；balance 为点加减系数配平方程式（瓶子和物品的 bottle 都可以不写）；
  /// collect 为看气泡收集氧气（仍带 bottles、items，结算页的知识回顾用它们，页面不再倒物品）。
  final String mode;

  /// 只有 mode=collect 才有：看气泡收集氧气之后的确认题。
  final List<CollectCheck> checks;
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
    final isBalance = r['mode'] == 'balance';
    final isCollect = r['mode'] == 'collect';
    final bl = isBalance && r['bottles'] == null ? const [] : r['bottles'];
    final il = r['items'];
    if (bl is! List || (!isBalance && bl.length < 2)) {
      throw FormatException('$id 至少 2 个瓶');
    }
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
      final b = isBalance ? '' : _str(i, 'bottle');
      if (!isBalance && !bids.contains(b)) {
        throw FormatException('$id 物品 $iid 指向不存在的瓶');
      }
      items.add(
        PourItem(
          id: iid,
          label: _str(i, 'label'),
          bottleId: b,
          why: _str(i, 'why'),
          eq: isBalance ? _parseEq(i['eq'], '$id/$iid') : null,
          art: (i['art'] as String?) ?? '',
          artFill: (i['artFill'] as num?)?.toDouble() ?? 0.5,
          artFlame: i['artFlame'] == true,
        ),
      );
    }
    for (final b in isBalance ? const <PourBottle>[] : bottles) {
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
        mode: isBalance
            ? 'balance'
            : isCollect
            ? 'collect'
            : '',
        checks: isCollect ? _parseChecks(r['checks'], id) : const [],
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('倒水分类数据为空');
  return out;
}

List<CollectCheck> _parseChecks(Object? v, String where) {
  if (v is! List || v.isEmpty) throw FormatException('$where 缺少 checks');
  final ids = <String>{};
  return [
    for (final c in v)
      if (c is Map && c['options'] is List && c['answer'] is num)
        () {
          final opts = [for (final o in c['options'] as List) '$o'];
          final ans = (c['answer'] as num).toInt();
          if (opts.length < 2 || ans < 0 || ans >= opts.length) {
            throw FormatException('$where 确认题选项或答案下标错误');
          }
          final id = _str(c, 'id');
          if (!ids.add(id)) throw FormatException('$where 确认题 id 重复：$id');
          return CollectCheck(
            id: id,
            question: _str(c, 'question'),
            options: opts,
            answer: ans,
            hint: _str(c, 'hint'),
            why: _str(c, 'why'),
          );
        }()
      else
        throw FormatException('$where 确认题格式错误'),
  ];
}

PourEquation _parseEq(Object? v, String where) {
  if (v is! Map) throw FormatException('$where 缺少 eq');
  List<PourSpecies> side(Object? l) {
    if (l is! List || l.isEmpty) throw FormatException('$where eq 一边为空');
    return [
      for (final e in l)
        if (e is List && e.length == 2 && e[0] is String && e[1] is Map)
          PourSpecies(e[0] as String, {
            for (final a in (e[1] as Map).entries)
              a.key as String: (a.value as num).toInt(),
          })
        else
          throw FormatException('$where eq 物质格式错误'),
    ];
  }

  return PourEquation(side(v['left']), side(v['right']));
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
