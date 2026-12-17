import 'package:flutter/services.dart' show AssetBundle;

import 'question.dart';
import 'unit1_question_loader.dart';
import 'chemistry_edition.dart';

/// E4 木炭、铁丝在氧气中燃烧（k004）题目与安全提示数据（H-10，0024：题目一律数据化）。
/// 格式与单元题目一致（parseUnitQuestions），题组标识为 [e4SetId]。
/// 单独成文件（同 E3），不并入单元题组，保持单元与课的解锁规则不变。
String get e4QuestionsAssetPath =>
    chemistryAssetPath('data/chemistry_unit2_e4_questions.json');
const String e4SetId = 'U2-E4';

/// E4 题目与每一步显示的安全提示。
class E4Content {
  const E4Content({required this.questions, required this.safetyNotice});

  final List<Question> questions;
  final String safetyNotice;
}

/// 解析 E4 数据文本。
E4Content parseE4Content(String raw) {
  final data = parseUnitQuestions(raw);
  return E4Content(
    questions: data.of(e4SetId),
    safetyNotice: data.safetyNoticeOf(e4SetId),
  );
}

/// 从资源包加载 E4 数据。
Future<E4Content> loadE4Content(AssetBundle bundle) async =>
    parseE4Content(await bundle.loadString(e4QuestionsAssetPath));
