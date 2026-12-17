import 'dart:io';

import 'package:lelexue_chemistry/content/chemistry_guide.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_content.dart';
import 'package:lelexue_chemistry/content/e1_question_loader.dart';
import 'package:lelexue_chemistry/content/e3_question_loader.dart';
import 'package:lelexue_chemistry/content/e4_question_loader.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';

export 'package:lelexue_chemistry/content/e1_question_loader.dart';
export 'package:lelexue_chemistry/content/e3_question_loader.dart';
export 'package:lelexue_chemistry/content/e4_question_loader.dart';
export 'package:lelexue_chemistry/content/unit1_question_loader.dart';

/// 测试用：从数据文件读取第一单元题组（0024：题目不在 Dart 中）。
/// flutter test 的工作目录为包根目录，资源路径与运行时一致。
Unit1QuestionSet loadUnit1Fixture() {
  return parseUnit1Questions(File(unit1QuestionsAssetPath).readAsStringSync());
}

/// 测试用：从数据文件读取 E2 题组（C2-02，题目不在 Dart 中）。
List<Question> loadE2Fixture() {
  final raw = File('assets/rj/g9a/data/chemistry_unit2_questions.json')
      .readAsStringSync();
  return parseUnitQuestions(raw).of('U2-E2');
}

/// 测试用：从数据文件读取 E4 题组（H-10，题目不在 Dart 中）。
E4Content loadE4ContentFixture() =>
    parseE4Content(File(e4QuestionsAssetPath).readAsStringSync());
List<Question> loadE4Fixture() => loadE4ContentFixture().questions;

/// 测试用：E2、E4 每一步显示的安全提示（数据文件）。
String e2SafetyNotice() => loadUnitFixture(2).safetyNoticeOf(unit2SetE2);
String e4SafetyNotice() => loadE4ContentFixture().safetyNotice;

/// 测试用：从数据文件读取下落选择 1★ 题目。
List<Question> loadU1DropFixture() {
  return parseU1DropQuestions(File(u1DropAssetPath).readAsStringSync());
}

/// 测试用：E1 氧气收集方法题目（C2-01，数据文件）。
final List<Question> e1Questions = parseE1Questions(
  File(e1QuestionsAssetPath).readAsStringSync(),
);

/// 测试用：E3 氧气检验题目（C2-03，数据文件）。
final List<Question> e3Questions = parseE3Questions(
  File(e3QuestionsAssetPath).readAsStringSync(),
);

/// 测试用：按单元号读取题组数据文件（C2-05）。
UnitQuestionSet loadUnitFixture(int unit) {
  return parseUnitQuestions(
    File(unitQuestionsAssetPath(unit)).readAsStringSync(),
  );
}

/// 测试用：从数据文件装入向导台词（H-11，台词不在 Dart 中）。
void installGuideFixture() {
  ChemistryGuides.current = ChemistryGuides.parse(
    File(guidesAssetPath).readAsStringSync(),
  );
}
