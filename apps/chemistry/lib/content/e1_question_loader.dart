import 'package:flutter/services.dart' show AssetBundle;

import 'question.dart';
import 'unit1_question_loader.dart';
import 'chemistry_edition.dart';

/// E1 氧气收集方法（k001）题目数据（C2-01，0024：题目一律数据化）。
/// 格式与单元题目一致（parseUnitQuestions），题组标识为 [e1SetId]。
String get e1QuestionsAssetPath =>
    chemistryAssetPath('data/chemistry_unit2_e1_questions.json');
const String e1SetId = 'U2-E1';

/// 解析 E1 题目文本。
List<Question> parseE1Questions(String raw) =>
    parseUnitQuestions(raw).of(e1SetId);

/// 从资源包加载 E1 题目。
Future<List<Question>> loadE1Questions(AssetBundle bundle) async =>
    parseE1Questions(await bundle.loadString(e1QuestionsAssetPath));
