import 'package:flutter/services.dart' show AssetBundle;

import 'question.dart';
import 'unit1_question_loader.dart';
import 'chemistry_edition.dart';

/// E3 氧气检验（k003）题目数据（C2-03，0024：题目一律数据化）。
/// 格式与单元题目一致（parseUnitQuestions），题组标识为 [e3SetId]。
String get e3QuestionsAssetPath =>
    chemistryAssetPath('data/chemistry_unit2_e3_questions.json');
const String e3SetId = 'U2-E3';

/// 解析 E3 题目文本。
List<Question> parseE3Questions(String raw) =>
    parseUnitQuestions(raw).of(e3SetId);

/// 从资源包加载 E3 题目。
Future<List<Question>> loadE3Questions(AssetBundle bundle) async =>
    parseE3Questions(await bundle.loadString(e3QuestionsAssetPath));
