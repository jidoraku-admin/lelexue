import 'package:flutter/services.dart' show rootBundle;

/// 题型挑战的题型清单（WBS 25.3）：题库 itemType、界面名称。
/// 选择题（choose）已是关卡与验收卷的主体，这里只列另外四类。
const questionTypeEntries = <({String itemType, String title})>[
  (itemType: 'listen_choose', title: '听选'),
  (itemType: 'transform', title: '句型转换'),
  (itemType: 'complete_dialogue', title: '补全对话'),
  (itemType: 'judge_passage', title: '阅读判断'),
];

/// 按单元读取各题型题库：assets/data/question_bank/`unit<N>_<itemType>.json`。
/// 文件缺失的题型不出现，不报错；新增单元只需新增题库文件。
class QuestionTypeBankRepository {
  const QuestionTypeBankRepository();

  static String bankPathFor(String unitAssetPath, String itemType) {
    final slash = unitAssetPath.lastIndexOf('/');
    final dir = slash < 0 ? '' : unitAssetPath.substring(0, slash + 1);
    final name = unitAssetPath.substring(slash + 1).replaceAll('.json', '');
    return '${dir}question_bank/${name}_$itemType.json';
  }

  /// 返回 itemType → 题库原文，只含存在的题库。
  Future<Map<String, String>> load(String unitAssetPath) async {
    final result = <String, String>{};
    for (final e in questionTypeEntries) {
      try {
        result[e.itemType] = await rootBundle.loadString(
          bankPathFor(unitAssetPath, e.itemType),
        );
      } catch (_) {
        // 该单元没有这类题库。
      }
    }
    return result;
  }
}
