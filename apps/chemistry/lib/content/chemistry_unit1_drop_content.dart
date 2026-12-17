import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'question.dart';
import 'chemistry_edition.dart';

/// 第一单元「下落选择」题目数据加载（学科内玩法，1★ 识别，对应 k001 物理变化与化学变化）。
///
/// 设计依据：docs/product/chemistry.md 第 2 节「下落选择：化学变化与物理变化判断（首批，化学需要）」。
/// 玩法留在化学学科内，不进入共通框架（见 #6 的 v0.17 更正记录）。
/// 题目数据位于 assets/<版本>/<册>/data/unit1_drop.json（决定 0024：题目与内容一律数据化，不写成 Dart 常量）。
/// 原创题干，不复制教材文字。草稿：题目上线前需真人审核（#23 审核第 5 条）。
///
/// 选项固定两个：[u1DropChemicalIndex] 为化学变化，[u1DropPhysicalIndex] 为物理变化。
const List<String> u1DropOptions = ['化学变化', '物理变化'];
const int u1DropChemicalIndex = 0;
const int u1DropPhysicalIndex = 1;

String get u1DropAssetPath => chemistryAssetPath('data/unit1_drop.json');

/// 解析下落选择数据文件（1★、2★ 同一格式）。格式不合法时抛出 FormatException。
List<Question> parseU1DropQuestions(String raw) {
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

/// 从资源包加载第一单元下落选择 1★ 题目。
Future<List<Question>> loadU1Drop(AssetBundle bundle) async {
  return parseU1DropQuestions(await bundle.loadString(u1DropAssetPath));
}
