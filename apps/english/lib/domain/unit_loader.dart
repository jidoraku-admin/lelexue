import 'dart:convert';

import 'package:shared/story_film/story_film_all.dart';

import 'knowledge_points.dart';
import 'option_shuffle.dart';
import 'unit.dart';

/// 把单元数据文件（assets/data/unitN.json）组装为单元。所有单元共用这一份代码。
///
/// 认词关每 [wordsPerLevel] 个词一关，干扰项取自同单元其他词，且不与正确释义重复；
/// 句型关与运用关使用 [unit1SentenceQuestions]、[unit1UseQuestions]；
/// Boss 从全部题目中等距抽取 [bossSize] 题。
class UnitLoader {
  const UnitLoader({
    this.wordsPerLevel = 8,
    this.bossSize = 12,
    this.reviewSize = 8,
    this.minLevelSize = 5,
  });

  /// 每关最少题数：认词关末尾不足时并入上一关，运用关不足时用句型题补齐。
  final int minLevelSize;

  final int wordsPerLevel;
  final int bossSize;
  final int reviewSize;

  Unit parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final words = (json['words'] as List)
        .map((e) => Word.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    final sentenceQuestions = ((json['sentenceQuestions'] as List?) ?? const [])
        .map((e) => Question.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final useQuestions = ((json['useQuestions'] as List?) ?? const [])
        .map((e) => Question.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    final levels = <Level>[];
    final wordQuestions = <Question>[];
    for (var i = 0; i < words.length; i += wordsPerLevel) {
      var end = (i + wordsPerLevel < words.length)
          ? i + wordsPerLevel
          : words.length;
      // 末尾剩余不足 minLevelSize 个词时并入本关，避免出现过短的关卡。
      if (words.length - end < minLevelSize) end = words.length;
      final qs = [for (var j = i; j < end; j++) _wordQuestion(words, j)];
      wordQuestions.addAll(qs);
      i = end - wordsPerLevel;
      levels.add(
        Level(
          id: 'word-${levels.length + 1}',
          stage: Stage.word,
          title: '认词关 ${levels.length + 1}',
          questions: qs,
          passRate: 0.6,
        ),
      );
    }

    // PEP 单元数据没有句型题、运用题时（题目由题库提供），不出对应关卡。
    if (sentenceQuestions.isNotEmpty) {
      levels.add(
        Level(
          id: 'sentence-1',
          stage: Stage.sentence,
          title: '句型关',
          questions: sentenceQuestions,
          passRate: 0.6,
        ),
      );
    }
    if (useQuestions.isNotEmpty) {
      levels.add(
        Level(
          id: 'use-1',
          stage: Stage.use,
          title: '运用关',
          questions: _padTo(useQuestions, sentenceQuestions),
          passRate: 0.6,
        ),
      );
    }

    final all = [...wordQuestions, ...sentenceQuestions, ...useQuestions];
    final step = all.length / bossSize;
    // Boss 不再与认词关原题一模一样：抽到词题时换成相反的问法（认词关英→中，Boss 就中→英并带图，可拼字）。
    final boss = [
      for (var k = 0; k < bossSize; k++)
        if ((k * step).floor() < wordQuestions.length)
          _wordQuestion(words, (k * step).floor(), flip: true)
        else
          all[(k * step).floor()],
    ];
    levels.add(
      Level(
        id: 'boss-1',
        stage: Stage.boss,
        title: '单元 Boss',
        questions: boss,
        passRate: 0.8,
      ),
    );

    return Unit(
      code: json['unit'] as String,
      title: json['title'] as String,
      scenario: (json['scenario'] as String?) ?? '',
      characters: [
        for (final c in (json['characters'] as List? ?? const []))
          Character.fromJson(c as Map<String, dynamic>),
      ],
      words: words,
      levels: levels,
      validation: json['validation'] as String,
      knowledgePoints: [
        for (final k in (json['knowledgePoints'] as List? ?? const []))
          KnowledgePoint.fromJson(k as Map<String, dynamic>),
      ],
      lessons: [
        for (final l in (json['lessons'] as List? ?? const []))
          LessonDef.fromJson(l as Map<String, dynamic>),
      ],
      storyFilm: StoryFilm.tryFromJson(json['storyFilm']),
    );
  }

  /// 题量不足 [minLevelSize] 时，从 [pool] 中取未出现的题补齐。
  List<Question> _padTo(List<Question> base, List<Question> pool) {
    final out = [...base];
    for (final q in pool) {
      if (out.length >= minLevelSize) break;
      if (out.every((e) => e.id != q.id)) out.add(q);
    }
    return out;
  }

  /// 第 [index] 个词的选择题。偶数题英文→中文，奇数题中文→英文，兼顾认读与记忆。
  /// 干扰项不得与正确答案的释义共享任何词段（如「你好」），否则孩子无法区分。
  Question _wordQuestion(List<Word> words, int index, {bool flip = false}) {
    final target = words[index];
    final forward = index.isEven != flip;
    String value(Word w) => forward ? w.zh : w.en;
    final targetTokens = _tokens(target.zh);
    final candidates = <Word>[
      for (var step = 1; step < words.length; step++)
        words[(index + step) % words.length],
    ];
    List<String> pick({required bool strict}) {
      final out = <String>[];
      for (final c in candidates) {
        if (out.length == 3) break;
        if (value(c) == value(target) || out.contains(value(c))) continue;
        if (strict && _tokens(c.zh).intersection(targetTokens).isNotEmpty) {
          continue;
        }
        out.add(value(c));
      }
      return out;
    }

    var distractors = pick(strict: true);
    if (distractors.length < 3) distractors = pick(strict: false);
    final qid = '${forward ? 'w' : 'wz'}-${target.en}';
    final raw = [value(target), ...distractors];
    // EN-T-366：按词 id 固定种子洗牌，答案位置不再随词序循环。
    final sh = shuffleOptions(qid, raw, 0);
    return Question(
      id: qid,
      prompt: forward ? target.en : target.zh,
      options: sh.options,
      answer: sh.answerIndex,
      picture: forward ? null : target.en,
      explanation: target.page > 0
          ? '${target.en} 的意思是「${target.zh}」（课本第 ${target.page} 页）。'
          : '${target.en} 的意思是「${target.zh}」。',
    );
  }

  /// 释义按分隔符切成词段，用于判断两个释义是否含义重叠。
  static Set<String> _tokens(String zh) => {
    for (final t in zh.split(RegExp(r'[；;，,（）()\s]+')))
      if (t.isNotEmpty) ...[t, synonymGroupOf(t) ?? t],
  };
}

/// 同义释义组（EN-T-505）：同组里的中文说的是同一个人，不能同时出现在选项里。
const List<Set<String>> synonymGroups = [
  {'妈妈', '母亲', '妈'},
  {'爸爸', '父亲', '爸'},
  {'奶奶', '姥姥', '祖母', '外祖母', '外婆'},
  {'爷爷', '外公', '祖父', '外祖父'},
];

/// 释义所在的义组编号（形如「#0」），不在任何义组返回 null。
String? synonymGroupOf(String token) {
  for (var i = 0; i < synonymGroups.length; i++) {
    if (synonymGroups[i].contains(token)) return '#$i';
  }
  return null;
}
