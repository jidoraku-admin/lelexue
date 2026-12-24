// 第三章 物态变化 · 概念关「升华和凝华」题目模型与解析（PH-IN-24：题目文案在
// assets/data/ch03-sublimation-concept.json，本文件不含题目内容）。
//
// 设计依据：docs/product/physics-ch3-new-gameplay-design.md 第 4 节（PH-305）。
// 4 道三态循环排序（Q1、Q2 各 2 个变体，用 S-21 SortOrder，mode = cyclic）加 1 道选择题。
// 学科适配层：把题目数据映射成 SortConfig，不改框架字段。
import 'dart:convert';

import 'package:shared/game_kit/game_kit.dart';

import 'data/choice_level.dart' show LevelFormatException;

import 'package:lelexue_physics/data/option_shuffle.dart';

/// 一道循环排序题的数据（物理侧，与框架解耦）。
class SublimationSortQuestion {
  const SublimationSortQuestion({
    required this.id,
    required this.prompt,
    required this.ring,
    required this.hints,
    required this.shuffleSeed,
    this.declared,
  });

  final String id;
  final String prompt;

  /// 环的期望顺序（首尾相接，任意旋转都算对）。
  final List<String> ring;

  /// 条目 → 提示（连续 3 次未全对后才显示，不给位置）。
  final Map<String, String> hints;
  final int shuffleSeed;

  /// 条目声明顺序；不写则同 [ring]。初始乱序由框架按 [shuffleSeed] 生成。
  final List<String>? declared;

  SortConfig toConfig({
    required AnswerReporter onAnswer,
    SortResultReporter? onResult,
  }) => SortConfig(
    onAnswer: onAnswer,
    id: id,
    items: [
      for (final l in declared ?? ring)
        SortItem(id: l, label: l, hint: hints[l]),
    ],
    expectedOrder: ring,
    shuffleSeed: shuffleSeed,
    mode: SortMode.cyclic,
    onResult: onResult,
  );
}

class SublimationChoiceQuestion {
  const SublimationChoiceQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
    required this.correctFeedback,
    required this.wrongFeedback,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String correctFeedback;
  final String wrongFeedback;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

/// 「升华和凝华」概念关：若干道循环排序题加一道选择题。
class SublimationLevel {
  const SublimationLevel({
    required this.id,
    required this.title,
    required this.sortNote,
    required this.sorts,
    required this.choice,
    required this.texts,
  });

  final String id;
  final String title;

  /// 排序题下方的操作说明。
  final String sortNote;
  final List<SublimationSortQuestion> sorts;
  final SublimationChoiceQuestion choice;

  int get total => sorts.length + 1;

  /// 页面文案（PH-IN-24：移出 Dart，键见 [sublimationTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }
}

const sublimationTextKeys = ['progress', 'next', 'finish', 'summary'];

/// 解析 ch03-sublimation-concept.json；格式不符合时抛 [LevelFormatException]。
SublimationLevel parseSublimationLevel(String source) {
  final root = _obj(jsonDecode(source), '关卡文件');
  final id = _str(root['id'], 'id');
  final sorts = <SublimationSortQuestion>[];
  final rawSorts = _list(root['sorts'], '$id.sorts');
  for (var i = 0; i < rawSorts.length; i++) {
    final w = '$id.sorts[$i]';
    final m = _obj(rawSorts[i], w);
    final ring = _strings(m['ring'], '$w.ring');
    if (ring.length < 2 || ring.toSet().length != ring.length) {
      throw LevelFormatException('$w.ring 至少 2 项且不重复');
    }
    final declared = m['declared'] == null
        ? null
        : _strings(m['declared'], '$w.declared');
    if (declared != null &&
        !(declared.toSet().containsAll(ring) &&
            declared.length == ring.length)) {
      throw LevelFormatException('$w.declared 须与 ring 含相同条目');
    }
    final hintsRaw = _obj(m['hints'], '$w.hints');
    final hints = {
      for (final e in hintsRaw.entries)
        e.key: _str(e.value, '$w.hints.${e.key}'),
    };
    final seed = m['shuffleSeed'];
    if (seed is! int) throw LevelFormatException('$w.shuffleSeed 须为整数');
    sorts.add(
      SublimationSortQuestion(
        id: _str(m['id'], '$w.id'),
        prompt: _str(m['prompt'], '$w.prompt'),
        ring: ring,
        declared: declared,
        hints: hints,
        shuffleSeed: seed,
      ),
    );
  }
  if (sorts.isEmpty) throw LevelFormatException('$id.sorts 不能为空');
  final c = _obj(root['choice'], '$id.choice');
  final rawOptions = _strings(c['options'], '$id.choice.options');
  final rawAnswer = c['answer'];
  if (rawOptions.length < 2 ||
      rawAnswer is! int ||
      rawAnswer < 0 ||
      rawAnswer >= rawOptions.length) {
    throw LevelFormatException('$id.choice 选项至少 2 项且 answer 须为合法下标');
  }
  // 选项排布（PH-IN-67）：按关卡 id 固定种子洗牌。
  final shuffled = shuffleOptions('$id|choice', rawOptions, rawAnswer);
  final options = shuffled.options;
  final answer = shuffled.answer;
  final texts = {
    for (final e in _obj(root['texts'], '$id.texts').entries)
      e.key: _str(e.value, '$id.texts.${e.key}'),
  };
  for (final k in sublimationTextKeys) {
    if (!texts.containsKey(k)) throw LevelFormatException('$id.texts 缺少 $k');
  }
  return SublimationLevel(
    id: id,
    texts: texts,
    title: _str(root['title'], '$id.title'),
    sortNote: _str(root['sortNote'], '$id.sortNote'),
    sorts: sorts,
    choice: SublimationChoiceQuestion(
      _str(c['prompt'], '$id.choice.prompt'),
      options: options,
      correctIndex: answer,
      correctFeedback: _str(c['correctFeedback'], '$id.choice.correctFeedback'),
      wrongFeedback: _str(c['wrongFeedback'], '$id.choice.wrongFeedback'),
    ),
  );
}

Map<String, dynamic> _obj(Object? v, String where) {
  if (v is Map<String, dynamic>) return v;
  throw LevelFormatException('$where 须为对象');
}

List<dynamic> _list(Object? v, String where) {
  if (v is List) return v;
  throw LevelFormatException('$where 须为数组');
}

String _str(Object? v, String where) {
  if (v is String && v.isNotEmpty) return v;
  throw LevelFormatException('$where 须为非空字符串');
}

List<String> _strings(Object? v, String where) => [
  for (final (i, e) in _list(v, where).indexed) _str(e, '$where[$i]'),
];
