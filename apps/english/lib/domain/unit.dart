/// 英语单元的领域模型（v0.16 §2.2 单元结构）。
library;

import 'package:shared/story_film/story_film_all.dart';

import 'knowledge_points.dart';

enum Stage { word, sentence, use, boss, remediation, review }

class Word {
  const Word({required this.en, required this.zh, this.page = 0});

  final String en;
  final String zh;
  final int page;

  factory Word.fromJson(Map<String, dynamic> json) => Word(
    en: json['en'] as String,
    zh: json['zh'] as String,
    page: (json['page'] as int?) ?? 0,
  );
}

/// 一道题。answer 为正确选项的下标。
class Question {
  const Question({
    required this.id,
    required this.prompt,
    required this.options,
    required this.answer,
    required this.explanation,
    this.knowledgePointId,
    this.knowledgePointIdsV1 = const [],
    this.picture,
    this.hint,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final int answer;
  final String explanation;

  /// 看图选词：若非空，表示以该英文词的图标作为题面（选项为英文词）。
  final String? picture;

  /// 提示（WBS 10.2）：指向规则、不直接给答案；为 null 表示本题没有提示。
  final String? hint;

  /// 所属知识点编码（格式 english.g<年级>.v<册>.u<单元>.k<序号>）。
  /// 未标注的题目（如认词题）为 null，不参与掌握记录。
  final String? knowledgePointId;

  /// v1 知识点编码（english.g3.v1.uNN.kNNN，题库逐题标注，可多个）；没有就是空。
  final List<String> knowledgePointIdsV1;

  factory Question.fromJson(Map<String, dynamic> json) => Question(
    id: json['id'] as String,
    prompt: json['prompt'] as String,
    options: (json['options'] as List).cast<String>(),
    answer: json['answer'] as int,
    explanation: json['explanation'] as String,
    knowledgePointId: json['knowledgePointId'] as String?,
    hint: json['hint'] as String?,
  );
}

class Level {
  const Level({
    required this.id,
    required this.stage,
    required this.title,
    required this.questions,
    required this.passRate,
  });

  final String id;
  final Stage stage;
  final String title;
  final List<Question> questions;

  /// 首次作答正确率达到该值即通过（数值为占位，后台可配，属小事）。
  final double passRate;

  bool get isBoss => stage == Stage.boss;
}

/// 单元中的角色（由数据决定，界面不写死）。
class Character {
  const Character({
    required this.id,
    required this.name,
    required this.kind,
    required this.asset,
    required this.line,
  });

  final String id;
  final String name;
  final String kind;

  /// 角色图片资源路径（SVG）。
  final String asset;

  /// 角色的台词，用于地图与提示。
  final String line;

  factory Character.fromJson(Map<String, dynamic> json) => Character(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: json['kind'] as String,
    asset: json['asset'] as String,
    line: json['line'] as String,
  );
}

/// 单元数据里的一课挂接（PEP 数据的 `lessons`）：本课的知识点 id 与词。
class LessonDef {
  const LessonDef({required this.knowledgePoints, required this.words});
  final Set<String> knowledgePoints;
  final Set<String> words;

  factory LessonDef.fromJson(Map<String, dynamic> json) => LessonDef(
    knowledgePoints: {
      for (final k in (json['knowledgePoints'] as List? ?? const []))
        k as String,
    },
    words: {for (final w in (json['words'] as List? ?? const [])) w as String},
  );
}

class Unit {
  const Unit({
    required this.code,
    required this.title,
    required this.scenario,
    required this.characters,
    required this.words,
    required this.levels,
    required this.validation,
    required this.knowledgePoints,
    this.lessons = const [],
    this.storyFilm,
  });

  final String code;
  final String title;
  final String scenario;
  final List<Character> characters;
  final List<Word> words;

  /// 不含补救关的基础关卡（认词、句型、运用、Boss）。
  final List<Level> levels;

  /// 数据校验结果，来自导出脚本。未通过时界面需标注待核对。
  final String validation;

  /// 本单元的知识点清单（来自单元数据文件）。为空的单元不显示单元验收入口。
  final List<KnowledgePoint> knowledgePoints;

  /// 单元数据自带的课挂接；为空时回退到 lesson_catalog 的旧表。
  final List<LessonDef> lessons;

  /// 单元故事片（S-59-f 的 storyFilm 数据项）；没有或字段不对为 null，单元页不显示卡片。
  final StoryFilm? storyFilm;

  bool get isValidated => validation == 'passed';

  Map<String, Question> get questionIndex => {
    for (final l in levels)
      for (final q in l.questions) q.id: q,
  };
}
