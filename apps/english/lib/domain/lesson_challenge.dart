/// 对话闯关（EN-T-247，设计 docs/product/english-learn-first-design.md §4）。
///
/// Unit 1 每课一关：角色说一句，孩子用本课句子回应，对方才回应、剧情才推进。
/// 选错不扣任何东西：对方自然追问一句并给提示，再试；不设倒计时、不排名、不影响星级。
/// 三档自选：基础（选整句）、标准（选词拼句）、提高（自己拼整句，无选项提示）。
library;

enum ChallengeTier { basic, standard, advanced }

String challengeTierLabel(ChallengeTier t) => switch (t) {
  ChallengeTier.basic => '基础',
  ChallengeTier.standard => '标准',
  ChallengeTier.advanced => '提高',
};

/// 比较前的归一化：不分大小写，忽略标点与多余空格，统一撇号。
String normalizeChallengeAnswer(String s) => s
    .replaceAll('’', "'")
    .toLowerCase()
    .replaceAll(RegExp(r"[^a-z0-9' ]"), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .join(' ');

class ChallengeTurn {
  const ChallengeTurn({
    required this.npcLine,
    required this.scene,
    required this.answer,
    required this.wrongSentences,
    required this.extraWords,
    required this.hint,
  });

  /// 角色说的话（英文）。
  final String npcLine;

  /// 情景提示（中文），告诉孩子这一句要做什么。
  final String scene;

  /// 正确的整句。
  final String answer;

  /// 基础档的错误选项。
  final List<String> wrongSentences;

  /// 标准档词库里除答案外的干扰词。
  final List<String> extraWords;

  /// 答错后的提示（中文）。
  final String hint;

  List<String> get answerWords => answer.split(' ');

  bool matches(String input) =>
      normalizeChallengeAnswer(input) == normalizeChallengeAnswer(answer);

  /// 基础档选项：答案放在第 [turnNo] % 3 位，顺序固定、可测试。
  List<String> basicOptions(int turnNo) {
    final opts = [...wrongSentences.take(2)];
    opts.insert(turnNo % (opts.length + 1), answer);
    return opts;
  }

  /// 标准档词库：答案词＋干扰词，按字母序排列（不靠随机，便于测试）。
  List<String> wordBank() {
    final all = [
      for (final w in answerWords) w.replaceAll(RegExp(r'[,.!?]'), ''),
      ...extraWords,
    ];
    all.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return all;
  }
}

class LessonChallenge {
  const LessonChallenge({
    required this.lessonNumber,
    required this.turns,
    required this.takeaway,
  });

  final int lessonNumber;
  final List<ChallengeTurn> turns;

  /// 「你刚才用到的道理」，通关后显示。
  final String takeaway;
}

/// 一次闯关的进度。答错只计次数用于提示，永不失败。
///
/// 错题回收小关：主关结束后，把答错过的句子再问一遍（只回收一轮，答对即过，
/// 回收中答错仍只给提示、不扣任何东西）。一句都没错则直接通关。
class ChallengeRun {
  ChallengeRun(this.challenge, {this.tier = ChallengeTier.basic})
    : _queue = [...challenge.turns];

  final LessonChallenge challenge;
  ChallengeTier tier;
  List<ChallengeTurn> _queue;
  int _index = 0;
  int _wrongInTurn = 0;
  bool _recycling = false;
  final List<ChallengeTurn> _missed = [];

  /// 当前这一关（主关或回收小关）里的第几句，从 0 开始。
  int get index => _index;

  /// 当前这一关一共几句。
  int get total => _queue.length;

  /// 是否正在回收小关。
  bool get recycling => _recycling;

  /// 本次闯关中答错过的句子数（主关里统计，回收开始后不变）。
  int get missedCount => _missed.length;

  bool get finished => _index >= _queue.length;
  ChallengeTurn? get current => finished ? null : _queue[_index];

  /// 本句答错的次数；到 2 次后提示里直接给出答案，不让孩子卡住。
  int get wrongInTurn => _wrongInTurn;
  bool get revealAnswer => _wrongInTurn >= 2;

  /// 提交一个答案：对则推进并返回 true；错则只记次数。
  bool submit(String input) {
    final t = current;
    if (t == null) return false;
    if (t.matches(input)) {
      if (_wrongInTurn > 0 && !_recycling && !_missed.contains(t)) {
        _missed.add(t);
      }
      _index++;
      _wrongInTurn = 0;
      if (_index >= _queue.length && !_recycling && _missed.isNotEmpty) {
        _recycling = true;
        _queue = [..._missed];
        _index = 0;
      }
      return true;
    }
    _wrongInTurn++;
    return false;
  }
}

LessonChallenge? lessonChallengeFor(String unitCode, int lessonNumber) {
  if (unitCode != 'Unit 1') return null;
  for (final c in unit1Challenges) {
    if (c.lessonNumber == lessonNumber) return c;
  }
  return null;
}

const List<LessonChallenge> unit1Challenges = [
  LessonChallenge(
    lessonNumber: 1,
    takeaway: "问名字用 What's your name?，回答用 I'm 加名字。",
    turns: [
      ChallengeTurn(
        npcLine: "Hi, I'm Amy.",
        scene: '守门的阿圆向你打招呼，你也介绍一下自己。',
        answer: "Hi, I'm Lele.",
        wrongSentences: ['Goodbye, Lele.', 'Good night, Lele.'],
        extraWords: ['Goodbye', 'night'],
        hint: "先说 Hi，再用 I'm 加名字。",
      ),
      ChallengeTurn(
        npcLine: "I'm Amy.",
        scene: '你想知道阿圆旁边这位朋友的名字，问问他。',
        answer: "What's your name?",
        wrongSentences: ["I'm your name.", 'Hello, name?'],
        extraWords: ["I'm", 'Hello'],
        hint: "问对方叫什么，用 What's your name?。",
      ),
      ChallengeTurn(
        npcLine: "What's your name?",
        scene: '朋友问你叫什么，告诉他。',
        answer: "I'm Lele.",
        wrongSentences: ["What's Lele?", 'Hello, your name.'],
        extraWords: ["What's", 'Hi'],
        hint: "回答名字，用 I'm 加名字。",
      ),
    ],
  ),
  LessonChallenge(
    lessonNumber: 2,
    takeaway: '问好要看时间：早上 Good morning!，下午 Good afternoon!，晚上 Good evening!。',
    turns: [
      ChallengeTurn(
        npcLine: 'Good morning!',
        scene: '早上，小栗向你问好。',
        answer: 'Good morning!',
        wrongSentences: ['Good afternoon!', 'Good evening!'],
        extraWords: ['afternoon', 'evening'],
        hint: '早上见面，说 Good morning!。',
      ),
      ChallengeTurn(
        npcLine: 'Hi, Lele!',
        scene: '现在是下午，团团向你打招呼，用合适的话回应。',
        answer: 'Good afternoon!',
        wrongSentences: ['Good morning!', 'Good evening!'],
        extraWords: ['morning', 'evening'],
        hint: '下午是 afternoon。',
      ),
      ChallengeTurn(
        npcLine: 'Hello!',
        scene: '天黑了，你在路灯下遇到阿圆，向他问好。',
        answer: 'Good evening!',
        wrongSentences: ['Good morning!', 'Good afternoon!'],
        extraWords: ['morning', 'afternoon'],
        hint: '晚上是 evening。',
      ),
    ],
  ),
  LessonChallenge(
    lessonNumber: 3,
    takeaway: '分别说 Goodbye! 或 Bye!，睡前对家人说 Good night!。',
    turns: [
      ChallengeTurn(
        npcLine: 'Goodbye!',
        scene: '天快黑了，团团挥手要回家，你也和他道别。',
        answer: 'Bye, Tuantuan!',
        wrongSentences: ['Hello, Tuantuan!', 'Good morning, Tuantuan!'],
        extraWords: ['Hello', 'Good'],
        hint: '分别时说 Bye 或 Goodbye。',
      ),
      ChallengeTurn(
        npcLine: 'Time for bed!',
        scene: '睡觉前，对爸爸说晚安。',
        answer: 'Good night, dad!',
        wrongSentences: ['Good morning, dad!', 'Hello, dad!'],
        extraWords: ['morning', 'Hello'],
        hint: '睡前说 Good night。',
      ),
      ChallengeTurn(
        npcLine: 'Bye, Lele!',
        scene: '放学了，向男老师 Mr Wang 道别。',
        answer: 'Goodbye, Mr Wang!',
        wrongSentences: ['Good morning, Mr Wang!', 'Hello, Mr Wang!'],
        extraWords: ['Hello', 'Miss'],
        hint: 'Mr 加姓称呼男老师，道别说 Goodbye。',
      ),
    ],
  ),
];
