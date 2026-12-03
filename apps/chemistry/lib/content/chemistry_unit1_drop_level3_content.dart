import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_unit1_drop_content.dart';
import 'question.dart';

/// 第一单元「下落选择」3★ 迁移题的数据加载（学科内玩法，对应 k001 物理变化与化学变化）。
///
/// 题目数据位于 assets/data/unit1_drop_level3.json（决定 0024：题目与内容一律数据化，不写成 Dart 常量）。
/// 玩法代码（页面与计分）留在 lib/slices/u1_drop_select/。3★ 为新语境，原创题干与解释，不复制教材文字。
/// 草稿：题目上线前需真人审核（#23 审核第 5 条）。3★ 的间隔复习配置未下发前，本题不参与复习队列。
const String u1DropLevel3AssetPath = 'assets/data/unit1_drop_level3.json';

/// 解析 unit1_drop_level3.json 的文本内容。格式不合法时抛出 FormatException。
List<Question> parseU1DropLevel3(String raw) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic>) {
    throw const FormatException('根节点必须是对象');
  }
  final kp = root['knowledgePointId'];
  if (kp is! String || kp.isEmpty) {
    throw const FormatException('缺少 knowledgePointId');
  }
  final level = root['level'];
  if (level is! int) {
    throw const FormatException('缺少 level');
  }
  final items = root['questions'];
  if (items is! List || items.isEmpty) {
    throw const FormatException('questions 必须是非空数组');
  }
  final out = <Question>[];
  for (final item in items) {
    final m = item as Map<String, dynamic>;
    final answer = m['answer'];
    final int answerIndex;
    if (answer == 'chemical') {
      answerIndex = u1DropChemicalIndex;
    } else if (answer == 'physical') {
      answerIndex = u1DropPhysicalIndex;
    } else {
      throw FormatException('answer 必须是 chemical 或 physical：$answer');
    }
    out.add(
      Question(
        id: m['id'] as String,
        knowledgePointId: kp,
        level: level,
        prompt: m['prompt'] as String,
        options: u1DropOptions,
        answerIndex: answerIndex,
        explanation: m['explanation'] as String,
      ),
    );
  }
  return out;
}

/// 从资源包加载第一单元下落选择 3★ 题目。
Future<List<Question>> loadU1DropLevel3(AssetBundle bundle) async {
  return parseU1DropLevel3(await bundle.loadString(u1DropLevel3AssetPath));
}
