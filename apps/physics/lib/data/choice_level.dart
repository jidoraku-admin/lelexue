// 选择题关卡的数据模型与解析（决定 0024：题目与内容走数据，不写 Dart 常量）。
//
// 新增一个选择题关卡只需：
// 1. 在 assets/data/ 下新增关卡文件（格式见 [ChoiceLevelLoader.parseLevel]）；
// 2. 在 assets/data/levels.json 的 levels 列表中登记一条。
// 不需要改动任何 Dart 代码。
import 'dart:convert';

import 'option_shuffle.dart';

/// 数据文件格式不符合要求时抛出，信息中写明出错的字段。
class LevelFormatException implements Exception {
  LevelFormatException(this.message);

  final String message;

  @override
  String toString() => 'LevelFormatException: $message';
}

class ChoiceQuestion {
  const ChoiceQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
    this.lesson,
    this.explain,
    this.group,
  });

  final String prompt;

  /// 答错时针对本题的讲解（可选）；没有就用关卡统一的答错提示。
  final String? explain;

  /// 同一课分多组出题时的组名（如 a、b；PH-IN-195）；未标注按 a 组。
  final String? group;

  /// 所属课键（形如 `chNN-lM`，PH-IN-10 按课筛选）；未标注为空。
  final String? lesson;
  final List<String> options;
  final int correctIndex;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

class ChoiceLevel {
  const ChoiceLevel({
    required this.id,
    required this.title,
    required this.correctFeedback,
    required this.wrongFeedback,
    required this.questions,
    required this.texts,
  });

  final String id;
  final String title;
  final String correctFeedback;
  final String wrongFeedback;
  final List<ChoiceQuestion> questions;

  /// 页面固定文案（PH-IN-24：移出 Dart，键见 [choiceTextKeys]；占位符写成花括号包名字）。
  final Map<String, String> texts;

  /// 取文案并代入占位符。
  String text(String key, [Map<String, Object> args = const {}]) {
    var t = texts[key]!;
    args.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
    return t;
  }

  /// 只保留属于 [lessonKey] 的题目（合并题库按课展示）；
  /// 题库尚未按课标注（没有任何题带该课键）时返回原关卡，不让入口变空。
  ChoiceLevel forLesson(String lessonKey, {String? group}) {
    final picked = [
      for (final q in questions)
        if (q.lesson == lessonKey &&
            (group == null || (q.group ?? 'a') == group))
          q,
    ];
    if (picked.isEmpty) return this;
    return ChoiceLevel(
      id: id,
      title: title,
      correctFeedback: correctFeedback,
      wrongFeedback: wrongFeedback,
      questions: picked,
      texts: texts,
    );
  }
}

const choiceTextKeys = [
  'progress',
  'next',
  'summary',
  'goLearn',
  'story',
  'backToLearn',
  'hint',
  'learnedAll',
  'learnedRequeued',
  'streak',
];

/// levels.json 中的一条登记：入口按钮文字与关卡文件路径。
class LevelIndexEntry {
  const LevelIndexEntry({
    required this.id,
    required this.entryLabel,
    required this.asset,
  });

  final String id;
  final String entryLabel;
  final String asset;
}

class ChoiceLevelLoader {
  const ChoiceLevelLoader();

  /// 解析关卡登记表：`{"levels": [{"id", "entryLabel", "asset"}]}`。
  List<LevelIndexEntry> parseIndex(String source) {
    final root = _object(jsonDecode(source), 'levels.json');
    final levels = _list(root['levels'], 'levels');
    final ids = <String>{};
    final entries = <LevelIndexEntry>[];
    for (var i = 0; i < levels.length; i++) {
      final m = _object(levels[i], 'levels[$i]');
      final id = _string(m['id'], 'levels[$i].id');
      if (!ids.add(id)) {
        throw LevelFormatException('levels[$i].id 重复：$id');
      }
      entries.add(
        LevelIndexEntry(
          id: id,
          entryLabel: _string(m['entryLabel'], 'levels[$i].entryLabel'),
          asset: _string(m['asset'], 'levels[$i].asset'),
        ),
      );
    }
    return entries;
  }

  /// 解析单个选择题关卡文件：
  /// `{"id", "type": "choice", "title", "feedback": {"correct", "wrong"},
  ///   "questions": [{"prompt", "options": [...], "answer": 下标}]}`。
  ChoiceLevel parseLevel(String source) {
    final root = _object(jsonDecode(source), '关卡文件');
    final id = _string(root['id'], 'id');
    final type = _string(root['type'], 'type');
    if (type != 'choice') {
      throw LevelFormatException('$id：type 只支持 choice，实际为 $type');
    }
    final feedback = _object(root['feedback'], '$id.feedback');
    final rawQuestions = _list(root['questions'], '$id.questions');
    if (rawQuestions.isEmpty) {
      throw LevelFormatException('$id.questions 不能为空');
    }
    final questions = <ChoiceQuestion>[];
    for (var i = 0; i < rawQuestions.length; i++) {
      final where = '$id.questions[$i]';
      final q = _object(rawQuestions[i], where);
      final options = [
        for (final (j, o) in _list(q['options'], '$where.options').indexed)
          _string(o, '$where.options[$j]'),
      ];
      if (options.length < 2) {
        throw LevelFormatException('$where.options 至少 2 项');
      }
      if (options.toSet().length != options.length) {
        throw LevelFormatException('$where.options 有重复选项');
      }
      final answer = q['answer'];
      if (answer is! int || answer < 0 || answer >= options.length) {
        throw LevelFormatException(
          '$where.answer 须为 0 到 ${options.length - 1} 的整数',
        );
      }
      final prompt = _string(q['prompt'], '$where.prompt');
      // PH-IN-69：按题序号轮换答案位置，使每个关卡文件占比 ≤50%。
      final sh = shuffleOptions('$id|$prompt', options, answer, slot: i);
      questions.add(
        ChoiceQuestion(
          prompt,
          options: sh.options,
          correctIndex: sh.answer,
          lesson: switch (q['lesson']) {
            null => null,
            final String l when l.trim().isNotEmpty => l,
            _ => throw LevelFormatException('$where.lesson 须为非空字符串'),
          },
          explain: switch (q['explain']) {
            final String e when e.trim().isNotEmpty => e,
            _ => null,
          },
          group: switch (q['group']) {
            final String g when g.trim().isNotEmpty => g,
            _ => null,
          },
        ),
      );
    }
    return ChoiceLevel(
      id: id,
      title: _string(root['title'], '$id.title'),
      correctFeedback: _string(feedback['correct'], '$id.feedback.correct'),
      wrongFeedback: _string(feedback['wrong'], '$id.feedback.wrong'),
      questions: questions,
      texts: {
        for (final k in choiceTextKeys)
          k: _string(_object(root['texts'], '$id.texts')[k], '$id.texts.$k'),
        // 可选：本关灯灯答错时的追问（没有就用全局的）。
        if (_object(root['texts'], '$id.texts')['lampAsk'] case final String a
            when a.trim().isNotEmpty)
          'lampAsk': a,
      },
    );
  }

  static Map<String, dynamic> _object(Object? v, String where) {
    if (v is Map<String, dynamic>) return v;
    throw LevelFormatException('$where 须为对象');
  }

  static List<dynamic> _list(Object? v, String where) {
    if (v is List<dynamic>) return v;
    throw LevelFormatException('$where 须为列表');
  }

  static String _string(Object? v, String where) {
    if (v is String && v.trim().isNotEmpty) return v;
    throw LevelFormatException('$where 须为非空字符串');
  }
}
