import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'question.dart';
import 'chemistry_edition.dart';

/// 第一单元「仪器配对」题目数据加载（学科内玩法，1★ 识别，对应 k002 仪器与基本操作）。
///
/// 题目数据位于 assets/<版本>/<册>/data/unit1_match.json（0024：题目与内容一律数据化，不写成 Dart 常量）。
/// 玩法代码（页面与计分）留在 lib/slices/u1_match/。原创题干与解释，不复制教材文字。
/// 草稿：题目上线前需真人审核（#23 审核第 5 条）。
String get u1MatchAssetPath => chemistryAssetPath('data/unit1_match.json');

/// 一轮配对：仪器与用途各 n 项。
class U1MatchRoundData {
  const U1MatchRoundData({
    required this.instruments,
    required this.uses,
    required this.correctUseIndexes,
    required this.explanations,
  });

  /// 仪器名称（左侧，按数据文件中的顺序显示）。
  final List<String> instruments;

  /// 用途描述（右侧，按 usesDisplayOrder 排列）。
  final List<String> uses;

  /// 第 i 件仪器的正确用途在 [uses] 中的下标。
  final List<int> correctUseIndexes;

  /// 第 i 件仪器配对后的原理解释。
  final List<String> explanations;
}

/// 一次仪器与用途匹配的判定结果（C1-03-c，学科内判定，CD-04）。
class U1MatchJudgement {
  const U1MatchJudgement({
    required this.correct,
    required this.correctUseIndex,
    required this.explanation,
  });

  final bool correct;

  /// 该仪器的正确用途在 [U1MatchRoundData.uses] 中的下标。
  final int correctUseIndex;

  /// 原理解释（答对答错都给，不扣分）。
  final String explanation;
}

/// 判定第 [instrumentIndex] 件仪器与第 [useIndex] 个用途是否匹配。下标越界抛 RangeError。
U1MatchJudgement judgeU1Match(
  U1MatchRoundData round,
  int instrumentIndex,
  int useIndex,
) {
  RangeError.checkValidIndex(
    instrumentIndex,
    round.instruments,
    'instrumentIndex',
  );
  RangeError.checkValidIndex(useIndex, round.uses, 'useIndex');
  final right = round.correctUseIndexes[instrumentIndex];
  return U1MatchJudgement(
    correct: right == useIndex,
    correctUseIndex: right,
    explanation: round.explanations[instrumentIndex],
  );
}

/// 解析后的单元数据。
class U1MatchUnit {
  const U1MatchUnit({required this.knowledgePointId, required this.rounds});

  final String knowledgePointId;
  final List<U1MatchRoundData> rounds;
}

/// 解析 unit1_match.json 的文本内容。格式不合法时抛出 FormatException。
U1MatchUnit parseU1MatchUnit(String raw) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic>) {
    throw const FormatException('根节点必须是对象');
  }
  final kp = root['knowledgePointId'];
  if (kp is! String || kp.isEmpty) {
    throw const FormatException('缺少 knowledgePointId');
  }
  final roundsJson = root['rounds'];
  if (roundsJson is! List || roundsJson.isEmpty) {
    throw const FormatException('rounds 必须是非空数组');
  }

  final rounds = <U1MatchRoundData>[];
  for (final r in roundsJson) {
    final items = (r as Map<String, dynamic>)['items'] as List;
    final order = (r['usesDisplayOrder'] as List).cast<int>();
    if (order.length != items.length ||
        order.toSet().length != items.length ||
        order.any((k) => k < 0 || k >= items.length)) {
      throw const FormatException('usesDisplayOrder 必须是 items 下标的排列');
    }
    final instruments = <String>[];
    final explanations = <String>[];
    final useByItem = <String>[];
    for (final item in items) {
      final m = item as Map<String, dynamic>;
      instruments.add(m['instrument'] as String);
      useByItem.add(m['use'] as String);
      explanations.add(m['explanation'] as String);
    }
    final uses = [for (final k in order) useByItem[k]];
    final correct = [for (var i = 0; i < items.length; i++) order.indexOf(i)];
    rounds.add(
      U1MatchRoundData(
        instruments: instruments,
        uses: uses,
        correctUseIndexes: correct,
        explanations: explanations,
      ),
    );
  }
  return U1MatchUnit(knowledgePointId: kp, rounds: rounds);
}

/// 从资源包加载第一单元配对数据。
Future<U1MatchUnit> loadU1MatchUnit(AssetBundle bundle) async {
  return parseU1MatchUnit(await bundle.loadString(u1MatchAssetPath));
}

/// 把配对轮次转换为计分用的作答题。每件仪器计为一道 1★ 题（选项为该轮的全部用途）。
List<Question> u1MatchQuestions(U1MatchUnit unit) {
  final out = <Question>[];
  for (var r = 0; r < unit.rounds.length; r++) {
    final round = unit.rounds[r];
    for (var i = 0; i < round.instruments.length; i++) {
      out.add(
        Question(
          id: 'u1match-r${r + 1}-i${i + 1}',
          knowledgePointId: unit.knowledgePointId,
          level: 1,
          prompt: round.instruments[i],
          options: round.uses,
          answerIndex: round.correctUseIndexes[i],
          explanation: round.explanations[i],
        ),
      );
    }
  }
  return out;
}
