import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'option_shuffle.dart';
import 'question.dart';
import 'chemistry_edition.dart';

/// 第一单元 1★、2★、3★ 题目的数据加载（0024：题目与内容一律数据化，不写成 Dart 常量）。
///
/// 数据位于 [unit1QuestionsAssetPath]。原创题干与解释，不复制教材文字。
/// 草稿：题目上线前需真人审核（#23 审核第 5 条），上线前需法务复核。
String get unit1QuestionsAssetPath =>
    chemistryAssetPath('data/chemistry_unit1_questions.json');

/// 第一单元各题组的标识（与数据文件中的 `sets[].set` 对应）。
const String unit1SetU1aL1 = 'U1A';
const String unit1SetU1bL1 = 'U1B';
const String unit1SetU1aL2 = 'U1A-L2';
const String unit1SetU1bL2 = 'U1B-L2';
const String unit1SetU1aL3 = 'U1A-L3';
const String unit1SetU1bL3 = 'U1B-L3';

/// 第二单元 2★ 题组标识（C2-05）。
const String unit2SetL2 = 'U2-L2';
const List<String> unit2Level3Sets = [
  'U2-K1-L3',
  'U2-K2-L3',
  'U2-K3-L3',
  'U2-K4-L3',
];

/// 解析后的单元题组（C2-00：各单元共用同一格式，第一单元沿用旧名 [Unit1QuestionSet]）。
class UnitQuestionSet {
  const UnitQuestionSet({
    required this.safetyTip,
    required this.sets,
    this.safetyNotices = const {},
  });

  /// 各玩法的安全提示（键如 E2、E4、k001；数据文件可选字段 safetyNotices）。
  final Map<String, String> safetyNotices;

  /// 取安全提示；缺少时抛出 StateError。
  String notice(String key) {
    final n = safetyNotices[key];
    if (n == null) {
      throw StateError('缺少安全提示 $key');
    }
    return n;
  }

  /// 加热类安全提示（U1B 解释中已包含，界面可单独展示）。
  final String safetyTip;

  /// 题组标识 → 题目列表。
  final Map<String, List<Question>> sets;

  /// 取题组；标识不存在时抛出 StateError（数据与代码不一致）。
  List<Question> of(String set) {
    final list = sets[set];
    if (list == null) {
      throw StateError('缺少题组 $set');
    }
    return list;
  }
}

/// 兼容旧名：第一单元题组即 [UnitQuestionSet]。
typedef Unit1QuestionSet = UnitQuestionSet;

/// 解析单元题目 JSON（如 chemistry_unit1_questions.json）的文本内容。格式不合法时抛出 FormatException。
UnitQuestionSet parseUnitQuestions(String raw) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic>) {
    throw const FormatException('根节点必须是对象');
  }
  final tip = root['safetyTip'];
  if (tip is! String || tip.isEmpty) {
    throw const FormatException('缺少 safetyTip');
  }
  final setsJson = root['sets'];
  if (setsJson is! List || setsJson.isEmpty) {
    throw const FormatException('sets 必须是非空数组');
  }

  final sets = <String, List<Question>>{};
  // C-IN-70：同一文件内按位置均衡放置正确项，避免题组小样本偏位。
  final balancer = SlotBalancer();
  final seenIds = <String>{};
  for (final s in setsJson) {
    if (s is! Map<String, dynamic>) {
      throw const FormatException('sets 的元素必须是对象');
    }
    final name = s['set'];
    if (name is! String || name.isEmpty || sets.containsKey(name)) {
      throw const FormatException('题组标识缺失或重复');
    }
    final qsJson = s['questions'];
    if (qsJson is! List || qsJson.isEmpty) {
      throw FormatException('题组 $name 的 questions 必须是非空数组');
    }
    final list = <Question>[];
    for (final q in qsJson) {
      if (q is! Map<String, dynamic>) {
        throw FormatException('题组 $name 含非法题目');
      }
      final id = q['id'];
      final kp = q['knowledgePointId'];
      final level = q['level'];
      final prompt = q['prompt'];
      final options = q['options'];
      final answerIndex = q['answerIndex'];
      final explanation = q['explanation'];
      if (id is! String ||
          kp is! String ||
          level is! int ||
          prompt is! String ||
          options is! List ||
          answerIndex is! int ||
          explanation is! String) {
        throw FormatException('题目字段类型不正确：$id');
      }
      if (!seenIds.add(id)) {
        throw FormatException('题目 id 重复：$id');
      }
      if (level < 1 || level > 3) {
        throw FormatException('题目等级必须为 1 至 3：$id');
      }
      final opts = options.cast<String>();
      if (opts.length < 2 || answerIndex < 0 || answerIndex >= opts.length) {
        throw FormatException('选项或答案下标不合法：$id');
      }
      final sh = placeOptions(
        id,
        opts,
        answerIndex,
        balancer.next(opts.length),
      );
      list.add(
        Question(
          id: id,
          knowledgePointId: kp,
          level: level,
          prompt: prompt,
          options: sh.options,
          answerIndex: sh.answerIndex,
          explanation: explanation,
        ),
      );
    }
    sets[name] = list;
  }
  final rawNotices = root['safetyNotices'];
  final notices = <String, String>{};
  if (rawNotices != null) {
    if (rawNotices is! Map<String, dynamic> ||
        rawNotices.values.any((v) => v is! String || v.isEmpty)) {
      throw const FormatException('safetyNotices 必须是字符串对象');
    }
    rawNotices.forEach((k, v) => notices[k] = v as String);
  }
  return UnitQuestionSet(safetyTip: tip, sets: sets, safetyNotices: notices);
}

/// 兼容旧名：解析第一单元题目。
Unit1QuestionSet parseUnit1Questions(String raw) => parseUnitQuestions(raw);

/// 第 [unit] 单元题目数据的资源路径（按单元号，C2-00）。
String unitQuestionsAssetPath(int unit) =>
    chemistryAssetPath('data/chemistry_unit${unit}_questions.json');

/// 从资源包按单元号加载题组。
Future<UnitQuestionSet> loadUnitQuestions(AssetBundle bundle, int unit) async {
  return parseUnitQuestions(
    await bundle.loadString(unitQuestionsAssetPath(unit)),
  );
}

/// 从资源包加载第一单元题组。
Future<Unit1QuestionSet> loadUnit1Questions(AssetBundle bundle) =>
    loadUnitQuestions(bundle, 1);
