import 'package:material_ui/material_ui.dart';

import '../domain/choose_question.dart';
import '../domain/dialogue_question.dart';
import '../domain/listen_choose_question.dart';
import '../domain/passage_question.dart';
import '../domain/transform_question.dart';
import 'choose_page.dart';
import 'dialogue_page.dart';
import 'listen_choose_page.dart';
import 'passage_page.dart';
import 'transform_page.dart';

/// 题型路由注册（WBS 9.7，英语-31）：题库 itemType 到页面的唯一写入点。
/// 新增题型只改这里。
typedef QuestionPageBuilder =
    Widget Function(
      String bankSource,
      void Function(int score, int total)? onFinished,
      void Function(String audioKey, double rate) onSpeak,
    );

final Map<String, QuestionPageBuilder> questionRoutes = {
  'choose': (src, done, _) =>
      ChoosePage(questions: parseChooseBank(src), onFinished: done),
  'listen_choose': (src, done, speak) => ListenChoosePage(
    questions: parseListenChooseBank(src),
    onSpeak: speak,
    onFinished: done,
  ),
  'complete_dialogue': (src, done, _) =>
      DialoguePage(questions: parseDialogueBank(src), onFinished: done),
  'transform': (src, done, _) =>
      TransformPage(questions: parseTransformBank(src), onFinished: done),
  'judge_passage': (src, done, _) =>
      PassagePage(questions: parsePassageBank(src), onFinished: done),
};

/// 按题型取页面；未注册的题型返回 null。
Widget? buildQuestionPage(
  String itemType,
  String bankSource, {
  void Function(int score, int total)? onFinished,
  void Function(String audioKey, double rate)? onSpeak,
}) {
  final b = questionRoutes[itemType];
  if (b == null) return null;
  return b(bankSource, onFinished, onSpeak ?? (_, _) {});
}
