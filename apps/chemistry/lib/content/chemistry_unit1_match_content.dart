import 'question.dart';

/// 第一单元「仪器配对」题目（学科内玩法，1★ 识别，对应 k002 仪器与基本操作）。
///
/// 设计依据：docs/product/chemistry.md 第 2 节「配对：仪器与用途配对（首批，化学需要）」。
/// 玩法留在化学学科内，不进入共通框架（见 #6 的 v0.17 更正记录）。
/// 原创题干与解释，不复制教材文字。草稿：题目上线前需真人审核（#23 审核第 5 条）。
///
/// 每轮 3 件仪器，各配一种用途；同一轮内的用途互不相同，配对唯一确定。
/// 每件仪器的第一次配对计为一次作答（与 QuizPage 一致计分，答错不扣分）。

/// 一轮配对的数据。
class U1MatchRoundData {
  const U1MatchRoundData({
    required this.instruments,
    required this.uses,
    required this.correctUseIndexes,
    required this.explanations,
  });

  /// 仪器名称（左侧，按顺序显示）。
  final List<String> instruments;

  /// 用途描述（右侧）。
  final List<String> uses;

  /// 第 i 件仪器的正确用途在 [uses] 中的下标。
  final List<int> correctUseIndexes;

  /// 第 i 件仪器配对后的原理解释（与 [instruments] 一一对应）。
  final List<String> explanations;
}

const String u1MatchKnowledgePointId = 'chemistry.g9.v1.u01.k002';

const List<U1MatchRoundData> u1MatchRounds = [
  U1MatchRoundData(
    instruments: ['试管', '量筒', '集气瓶'],
    uses: [
      '收集和暂存少量气体',
      '少量试剂的反应容器',
      '量取一定体积的液体',
    ],
    correctUseIndexes: [1, 2, 0],
    explanations: [
      '试管用于少量试剂的反应，可以直接加热；加热时液体不超过试管容积的三分之一。',
      '量筒只用于量取一定体积的液体，不能作反应容器，也不能加热。',
      '集气瓶用于收集和暂存少量气体，瓶口可以用玻璃片盖住。',
    ],
  ),
  U1MatchRoundData(
    instruments: ['酒精灯', '胶头滴管', '烧杯'],
    uses: [
      '吸取和滴加少量液体',
      '较多量液体的反应容器或配制溶液',
      '加热',
    ],
    correctUseIndexes: [2, 0, 1],
    explanations: [
      '酒精灯是常用的加热仪器，应使用外焰加热；禁止用一只酒精灯去引燃另一只。',
      '胶头滴管用于吸取和滴加少量液体，滴加时不要伸入容器内部。',
      '烧杯用于较多量液体的反应或配制溶液，加热时需要垫上石棉网。',
    ],
  ),
];

/// 把配对轮次转换为计分用的作答题。每件仪器计为一道 1★ 题（选项为该轮的全部用途）。
List<Question> u1MatchQuestions() {
  final out = <Question>[];
  for (var r = 0; r < u1MatchRounds.length; r++) {
    final round = u1MatchRounds[r];
    for (var i = 0; i < round.instruments.length; i++) {
      out.add(
        Question(
          id: 'u1match-r${r + 1}-i${i + 1}',
          knowledgePointId: u1MatchKnowledgePointId,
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
