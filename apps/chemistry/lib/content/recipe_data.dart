import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// 「实验配方」玩法数据（C-IN-15，设计 docs/product/chemistry-learn-first-design.md 第 4 节）。
/// 内容在 assets/<版本>/<册>/data/recipes.json（C-IN-22，H-9），代码只读；知识点依据课本内容提要自写，不含课本原文（0003/0012）。
/// 文案不含剂量与在家操作；错误只给温和文字，不出吓人画面（0043）。
enum RecipeTier { basic, standard, advanced }

extension RecipeTierLabel on RecipeTier {
  String get label => switch (this) {
    RecipeTier.basic => '基础（有步骤提示）',
    RecipeTier.standard => '标准（提示可按需看）',
    RecipeTier.advanced => '提高（无提示，多一个干扰项）',
  };
}

/// 实验台上可以放东西的位置（id → 给孩子看的名字）。
/// 位置的画面坐标在 lib/slices/recipe/recipe_bench.dart。
const Map<String, String> recipeZoneLabels = {
  'tube': '试管',
  'rack': '试管架',
  'lamp': '酒精灯',
  'flame': '火焰上方',
  'beaker': '烧杯',
  'candle': '蜡烛',
  'damp': '潮湿处',
  'verdict': '判定牌',
  // 气体制取台面（gas）
  'gstand': '铁架台',
  'gtube': '试管',
  'glamp': '酒精灯',
  'gtrough': '水槽',
  'gjar': '集气瓶口',
  'gtable': '桌面',
  // 二氧化碳制取台面（co2）
  'cflask': '锥形瓶',
  'cfunnel': '长颈漏斗',
  'cjar': '集气瓶',
  'cmouth': '集气瓶口',
  'clime': '澄清石灰水',
  // 电解水台面（water）
  'wtank': '水电解器',
  'wneg': '负极管口',
  'wpos': '正极管口',
  'wpower': '直流电源',
  'wnote': '实验记录',
  // 燃烧条件台面（burn）
  'bbeaker': '烧杯热水',
  'bunder': '水中',
  'bplate': '铜片',
  'bnote': '实验记录',
  // 分子运动台面（diffuse）
  'dA': 'A 烧杯',
  'dB': 'B 烧杯',
  'dC': '大烧杯罩',
  'dK': '试管',
  'dN': '实验记录',
  // 灭火原理台面（candle）
  'kc1': '第一支蜡烛',
  'kc2': '第二支蜡烛',
  'kc3': '第三支蜡烛',
  'knote': '实验记录',
  // 石蕊纸花台面（litmus）
  'lf1': '第一朵纸花',
  'lf2': '第二朵纸花',
  'lf3': '第三朵纸花',
  'ljar': '集气瓶',
  'ldry': '吹风机',
  'lnote': '实验记录',
  // 铁丝在氧气中燃烧台面（iron）
  'iWire': '铁丝',
  'iLamp': '酒精灯',
  'iMatch': '火柴',
  'iBottle': '氧气瓶',
  'iNote': '实验记录',
  // 测定空气里氧气含量台面（air）
  'aJar': '集气瓶',
  'aStopper': '瓶口塞子',
  'aClamp': '乳胶管弹簧夹',
  'aSpoon': '燃烧匙',
  'aLamp': '酒精灯',
  'aBeaker': '烧杯',
  'aNote': '实验记录',
  // 木炭还原氧化铜台面（cuo）
  'utube': '试管',
  'ulime': '澄清石灰水',
  'uclamp': '弹簧夹',
  'ulamp': '酒精灯',
  'upaper': '纸',
  // 质量守恒台面（mass）
  'mflask': '锥形瓶',
  'mneck': '瓶口',
  'mscale': '天平',
  'mgauze': '陶土网上',
  'mnote': '实验记录',
  // 甲烷燃烧台面（methane）
  'qpipe': '导管尖嘴',
  'qflame': '火焰上方',
  'qbeaker': '烧杯',
  'qnote': '实验记录',
};

/// 台面画法：heat＝加热试管，change＝辨别变化，gas＝气体制取装置，co2＝二氧化碳制取，water＝电解水，burn＝燃烧条件，mass＝质量守恒（铜粉加热称量）。
const Set<String> recipeBenchScenes = {
  'heat',
  'change',
  'gas',
  'co2',
  'water',
  'burn',
  'diffuse',
  'air',
  'iron',
  'candle',
  'litmus',
  'cuo',
  'mass',
  'methane',
};

/// 一步里要完成的一次真操作：把「卡」放到台面的「位置」，成功后台面状态按 [effect] 更新。
class RecipeOp {
  const RecipeOp({
    required this.card,
    required this.zone,
    required this.effect,
  });

  /// 仪器/药品/动作卡上的字（一步之内不重复）。
  final String card;
  final String zone;

  /// 台面状态变化（键、值都是字符串，由 RecipeBenchPainter 读取）。
  final Map<String, String> effect;
}

/// 放错了也不扣分的干扰卡；[nudge] 为空时用该步的 nudge。
class RecipeDecoy {
  const RecipeDecoy({required this.label, this.nudge, this.mishap});
  final String label;
  final String? nudge;

  /// 做错时台面上出现的「出事」短字（如「试管炸裂」「水倒吸」），为空时只显示通用标记。
  final String? mishap;
}

class RecipeStep {
  const RecipeStep({
    required this.id,
    required this.prompt,
    required this.correct,
    required this.wrongs,
    required this.distractor,
    required this.hint,
    required this.nudge,
    required this.why,
    this.ops = const [],
    this.decoys = const [],
    this.anyOrder = false,
  });

  /// 真操作：非空时本步改为「拖/点卡到台面位置」，按顺序做完才算过；
  /// 为空则保持三选一（第二到七单元的老数据不用改）。
  final List<RecipeOp> ops;

  /// 配合 [ops] 的干扰卡，3 张：基础/标准档出现前 2 张，提高档 3 张全出。
  final List<RecipeDecoy> decoys;

  /// 为 true 时本步的几个操作可以按任意顺序做（如取两种药品）；默认按顺序。
  final bool anyOrder;

  bool get handsOn => ops.isNotEmpty;

  final String id;
  final String prompt;
  final String correct;

  /// 基础、标准档出现的两个错误选项。
  final List<String> wrongs;

  /// 提高档多出的干扰项。
  final String distractor;
  final String hint;

  /// 选错后的温和提示（不出现吓人描述）。
  final String nudge;

  /// 选对后的一句为什么。
  final String why;
}

class Recipe {
  const Recipe({
    required this.lessonShortId,
    required this.title,
    required this.intro,
    required this.steps,
    required this.takeaway,
    this.benchScene,
    this.benchInit = const {},
    this.alsoLessons = const [],
  });

  /// 课本讲这个实验的课题也放同一个入口（进度仍记在 [lessonShortId] 名下，共用一份）。
  final List<String> alsoLessons;

  /// 实验台画法；null 表示全部步骤都是三选一，不画台面。
  final String? benchScene;

  /// 台面开始时的状态（见 [RecipeOp.effect]）。
  final Map<String, String> benchInit;

  final String lessonShortId;
  final String title;
  final String intro;
  final List<RecipeStep> steps;

  /// 游戏结束的「你刚才用到的道理」（B1）。
  final List<String> takeaway;
}

String get recipesAssetPath => chemistryAssetPath('data/recipes.json');

Never _bad(String msg) => throw FormatException('配方数据：$msg');

String _str(Map m, String k, String where) {
  final v = m[k];
  if (v is! String || v.isEmpty) _bad('$where 缺少 $k');
  return v;
}

List<String> _strs(Map m, String k, String where) {
  final v = m[k];
  if (v is! List || v.any((e) => e is! String || e.isEmpty)) {
    _bad('$where 的 $k 应为非空字符串列表');
  }
  return v.cast<String>();
}

Map<String, String> _strMap(Object? v, String where) {
  if (v == null) return const {};
  if (v is! Map) _bad('$where 应为对象');
  final out = <String, String>{};
  for (final e in v.entries) {
    if (e.key is! String || e.value is! String) _bad('$where 的键值应为字符串');
    out[e.key as String] = e.value as String;
  }
  return out;
}

List<RecipeOp> _parseOps(Object? raw, String sid) {
  if (raw == null) return const [];
  if (raw is! List) _bad('$sid 的 ops 应为列表');
  final ops = <RecipeOp>[];
  for (final o in raw) {
    if (o is! Map) _bad('$sid 的 ops 应为对象列表');
    final card = _str(o, 'card', sid);
    final zone = _str(o, 'zone', sid);
    if (!recipeZoneLabels.containsKey(zone)) _bad('$sid 的位置 $zone 不存在');
    if (ops.any((x) => x.card == card)) _bad('$sid 的操作卡重复（$card）');
    ops.add(
      RecipeOp(card: card, zone: zone, effect: _strMap(o['effect'], sid)),
    );
  }
  return ops;
}

List<RecipeDecoy> _parseDecoys(Object? raw, String sid, List<RecipeOp> ops) {
  if (ops.isEmpty) return const [];
  if (raw is! List || raw.length != 3) _bad('$sid 应有 3 张干扰卡');
  final out = <RecipeDecoy>[];
  for (final d in raw) {
    if (d is! Map) _bad('$sid 的干扰卡应为对象');
    final label = _str(d, 'label', sid);
    if (ops.any((o) => o.card == label) || out.any((x) => x.label == label)) {
      _bad('$sid 的卡重复（$label）');
    }
    final n = d['nudge'];
    if (n != null && (n is! String || n.isEmpty)) _bad('$sid 的 nudge 应为文字');
    final m = d['mishap'];
    if (m != null && (m is! String || m.isEmpty)) _bad('$sid 的 mishap 应为文字');
    out.add(
      RecipeDecoy(label: label, nudge: n as String?, mishap: m as String?),
    );
  }
  return out;
}

/// 解析并校验配方数据；格式不对抛 [FormatException]。
List<Recipe> parseRecipes(String json) {
  final root = jsonDecode(json);
  if (root is! Map || root['recipes'] is! List) _bad('缺少 recipes');
  final out = <Recipe>[];
  for (final r in (root['recipes'] as List)) {
    if (r is! Map) _bad('配方应为对象');
    final id = _str(r, 'lessonShortId', '配方');
    if (out.any((o) => o.lessonShortId == id || o.alsoLessons.contains(id))) {
      _bad('课重复（$id）');
    }
    final rawSteps = r['steps'];
    if (rawSteps is! List || rawSteps.isEmpty) _bad('$id 没有步骤');
    final steps = <RecipeStep>[];
    for (final s in rawSteps) {
      if (s is! Map) _bad('$id 步骤应为对象');
      final sid = _str(s, 'id', id);
      final wrongs = _strs(s, 'wrongs', sid);
      if (wrongs.length != 2) _bad('$sid 应有两个错误选项');
      final ops = _parseOps(s['ops'], sid);
      steps.add(
        RecipeStep(
          ops: ops,
          anyOrder: s['anyOrder'] == true,
          decoys: _parseDecoys(s['decoys'], sid, ops),
          id: sid,
          prompt: _str(s, 'prompt', sid),
          correct: _str(s, 'correct', sid),
          wrongs: wrongs,
          distractor: _str(s, 'distractor', sid),
          hint: _str(s, 'hint', sid),
          nudge: _str(s, 'nudge', sid),
          why: _str(s, 'why', sid),
        ),
      );
    }
    final scene = r['benchScene'];
    if (scene != null && !recipeBenchScenes.contains(scene)) {
      _bad('$id 的 benchScene 不认识（$scene）');
    }
    if (steps.any((x) => x.handsOn) && scene == null) {
      _bad('$id 有真操作步骤，需要 benchScene');
    }
    final also = r['alsoLessons'] == null
        ? const <String>[]
        : _strs(r, 'alsoLessons', id);
    if (also.any(
      (a) => out.any((o) => o.lessonShortId == a || o.alsoLessons.contains(a)),
    )) {
      _bad('$id 的 alsoLessons 与别的配方重复');
    }
    out.add(
      Recipe(
        benchScene: scene as String?,
        benchInit: _strMap(r['benchInit'], id),
        lessonShortId: id,
        alsoLessons: r['alsoLessons'] == null
            ? const []
            : _strs(r, 'alsoLessons', id),
        title: _str(r, 'title', id),
        intro: _str(r, 'intro', id),
        steps: steps,
        takeaway: _strs(r, 'takeaway', id),
      ),
    );
  }
  return out;
}

/// 读取本册配方；文件缺失或损坏时为空（只少「闯」入口，不影响学与练）。
Future<List<Recipe>> loadRecipes(AssetBundle bundle) async {
  try {
    return parseRecipes(await bundle.loadString(recipesAssetPath));
  } catch (_) {
    return const [];
  }
}

Recipe? recipeIn(List<Recipe> recipes, String lessonShortId) {
  for (final r in recipes) {
    if (r.lessonShortId == lessonShortId ||
        r.alsoLessons.contains(lessonShortId)) {
      return r;
    }
  }
  return null;
}
