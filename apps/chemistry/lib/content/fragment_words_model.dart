import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// C-IN-83 碎片拼词的数据与判定（纯 Dart）。
/// 上方列出目标（化学式或物质名），下方散着碎片，按顺序拼对就划掉。
String get fragmentWordsAssetPath =>
    chemistryAssetPath('data/chemistry_fragment_words.json');

class FragmentTarget {
  const FragmentTarget({
    required this.id,
    required this.prompt,
    required this.answer,
    required this.learn,
  });
  final String id;
  final String prompt;

  /// 正确答案的碎片序列（元素符号、下标数字、汉字）。
  final List<String> answer;

  /// 过关页「学到的内容」点开后的解释。
  final String learn;

  String get text => answer.join();
}

class FragmentLevel {
  const FragmentLevel({
    required this.id,
    required this.knowledgePointId,
    required this.level,
    required this.title,
    required this.targets,
    required this.extraFragments,
    required this.explain,
    this.twinOnly = false,
  });

  /// 只作「答错回到学习后换一关」用的备用关（C-IN-284）：不进课里的入口，学生不会多出一个要玩的关。
  final bool twinOnly;

  final String id;
  final String knowledgePointId;
  final int level;
  final String title;
  final List<FragmentTarget> targets;
  final List<String> extraFragments;
  final String explain;

  /// 碎片池：所有目标的碎片加干扰碎片，按固定规则打散（不随机，便于测试）。
  List<String> get pool {
    final all = [for (final t in targets) ...t.answer, ...extraFragments];
    final out = <String>[];
    for (var k = 0; k < 3; k++) {
      for (var i = k; i < all.length; i += 3) {
        out.add(all[i]);
      }
    }
    return out;
  }
}

enum FragmentVerdict { incomplete, correct, wrong }

/// 已选碎片与目标长度一致时才判定；顺序须完全一致。
FragmentVerdict judgeFragments(FragmentTarget t, List<String> picked) {
  if (picked.length < t.answer.length) return FragmentVerdict.incomplete;
  if (picked.length > t.answer.length) return FragmentVerdict.wrong;
  for (var i = 0; i < picked.length; i++) {
    if (picked[i] != t.answer[i]) return FragmentVerdict.wrong;
  }
  return FragmentVerdict.correct;
}

List<FragmentLevel> parseFragmentLevels(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('碎片拼词数据不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['levels'] is! List) {
    throw const FormatException('碎片拼词数据缺少 levels');
  }
  final ids = <String>{};
  final out = <FragmentLevel>[];
  for (final r in root['levels'] as List) {
    if (r is! Map) throw const FormatException('关卡项须为对象');
    final id = _str(r, 'id');
    if (!ids.add(id)) throw FormatException('关卡 id 重复：$id');
    final tl = r['targets'];
    if (tl is! List || tl.isEmpty) throw FormatException('$id 缺少 targets');
    final tids = <String>{};
    final targets = <FragmentTarget>[];
    for (final t in tl) {
      if (t is! Map) throw FormatException('$id 目标项须为对象');
      final tid = _str(t, 'id');
      if (!tids.add(tid)) throw FormatException('$id 目标 id 重复：$tid');
      final a = t['answer'];
      if (a is! List || a.isEmpty || a.any((e) => e is! String || e.isEmpty)) {
        throw FormatException('$id/$tid answer 须为非空字符串数组');
      }
      targets.add(
        FragmentTarget(
          id: tid,
          prompt: _str(t, 'prompt'),
          answer: a.cast<String>(),
          learn: _str(t, 'learn'),
        ),
      );
    }
    final ex = r['extraFragments'];
    out.add(
      FragmentLevel(
        id: id,
        knowledgePointId: _str(r, 'knowledgePointId'),
        level: (r['level'] as num?)?.toInt() ?? 1,
        title: _str(r, 'title'),
        targets: targets,
        extraFragments: ex is List ? ex.cast<String>() : const [],
        explain: _str(r, 'explain'),
        twinOnly: r['twinOnly'] == true,
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('碎片拼词数据为空');
  return out;
}

String _str(Map m, String k) {
  final v = m[k];
  if (v is! String || v.trim().isEmpty) throw FormatException('缺少字段 $k');
  return v;
}

Future<List<FragmentLevel>> loadFragmentLevels(AssetBundle bundle) async =>
    parseFragmentLevels(await bundle.loadString(fragmentWordsAssetPath));
