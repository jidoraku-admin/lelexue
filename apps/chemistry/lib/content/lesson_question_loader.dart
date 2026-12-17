import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'question.dart';
import 'chemistry_edition.dart';

/// 按课补题（C-IN-6 数据，C-IN-8 接入入口）：课 id → 该课补充的选择题。
String get lessonQuestionsAssetPath =>
    chemistryAssetPath('data/chemistry_lesson_questions.json');

Map<String, List<Question>> parseLessonQuestions(String raw) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic> || root['questions'] is! List) {
    throw const FormatException('按课补题：questions 必须是数组');
  }
  final out = <String, List<Question>>{};
  for (final q in root['questions'] as List) {
    if (q is! Map<String, dynamic>) {
      throw const FormatException('按课补题：题目必须是对象');
    }
    final options = (q['options'] as List).cast<String>();
    final answer = q['answerIndex'];
    if (answer is! int || answer < 0 || answer >= options.length) {
      throw FormatException('按课补题：答案下标无效 ${q['id']}');
    }
    out
        .putIfAbsent(q['lesson'] as String, () => [])
        .add(
          Question(
            id: q['id'] as String,
            knowledgePointId: q['knowledgePointId'] as String,
            level: q['level'] as int,
            prompt: q['prompt'] as String,
            options: options,
            answerIndex: answer,
            explanation: q['explanation'] as String,
          ),
        );
  }
  return out;
}

Future<Map<String, List<Question>>> loadLessonQuestions(
  AssetBundle bundle,
) async =>
    parseLessonQuestions(await bundle.loadString(lessonQuestionsAssetPath));
