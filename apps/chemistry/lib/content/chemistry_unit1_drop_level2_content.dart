import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_unit1_drop_content.dart';
import 'question.dart';
import 'chemistry_edition.dart';

/// 第一单元「下落选择」2★ 应用题的数据加载（学科内玩法，对应 k001 物理变化与化学变化）。
///
/// 题目数据位于 assets/<版本>/<册>/data/unit1_drop_level2.json（决定 0024：题目与内容一律数据化，不写成 Dart 常量）。
/// 玩法代码（页面与计分）留在 lib/slices/u1_drop_select/。原创题干与解释，不复制教材文字。
/// 草稿：题目上线前需真人审核（#23 审核第 5 条）。
String get u1DropLevel2AssetPath =>
    chemistryAssetPath('data/unit1_drop_level2.json');

/// 解析 unit1_drop_level2.json 的文本内容。格式不合法时抛出 FormatException。
List<Question> parseU1DropLevel2(String raw) => parseU1DropQuestions(raw);

/// 从资源包加载第一单元下落选择 2★ 题目。
Future<List<Question>> loadU1DropLevel2(AssetBundle bundle) async {
  return parseU1DropLevel2(await bundle.loadString(u1DropLevel2AssetPath));
}
