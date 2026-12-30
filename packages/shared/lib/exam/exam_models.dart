/// 单元测试／期中／期末考试的数据模型（S-82-a，决定 0096）。
/// 依据 docs/architecture/shared/unit-exam.md。纯 Dart，不读存储、不读时钟。
library exam_models;

/// 知识点分类（掌握标准 v2，决定 0097）：A 核心、B 识记、C 了解。
enum ExamKpClass { a, b, c }

ExamKpClass? examKpClassFromCode(String code) => switch (code) {
      'A' => ExamKpClass.a,
      'B' => ExamKpClass.b,
      'C' => ExamKpClass.c,
      _ => null,
    };

/// 考试类型。
enum ExamKind { unit, midterm, final_ }

/// 考试范围：单元测试带 unitId；期中、期末不带。
class ExamScope {
  const ExamScope._(this.kind, this.unitId);
  const ExamScope.midterm() : this._(ExamKind.midterm, null);
  const ExamScope.final_() : this._(ExamKind.final_, null);
  factory ExamScope.unit(String unitId) {
    if (!RegExp(r'^[a-z0-9._-]+$').hasMatch(unitId)) {
      throw ArgumentError.value(unitId, 'unitId', 'must match [a-z0-9._-]+');
    }
    return ExamScope._(ExamKind.unit, unitId);
  }

  final ExamKind kind;
  final String? unitId;

  /// 存储用 scope 片段（再由 ProgressKey 加前缀 exam.）。
  String get id => switch (kind) {
        ExamKind.unit => 'unit-$unitId',
        ExamKind.midterm => 'midterm',
        ExamKind.final_ => 'final',
      };

  @override
  bool operator ==(Object other) => other is ExamScope && other.id == id;
  @override
  int get hashCode => id.hashCode;
  @override
  String toString() => 'ExamScope($id)';
}

/// 一道可自动判分的考题（由各科适配器从题库转来）。
class ExamQuestion {
  const ExamQuestion({
    required this.id,
    required this.kpId,
    required this.unitId,
    required this.kind,
    required this.prompt,
    required this.answers,
    this.options = const [],
    this.explanation = '',
    this.examPool,
    this.extraKpIds = const [],
    this.params = const {},
  });

  final String id;
  final String kpId;

  /// 题库里的 params（听力录音 audio、配图标识等），渲染时由学科的 figureBuilder 读取。
  final Map<String, Object?> params;

  /// 同时考到的其他知识点（决定 0097：一题可记两三个相关点，每个点各记一次结果）。
  final List<String> extraKpIds;

  /// 本题考到的全部知识点（主知识点在前）。
  List<String> get kpIds => [kpId, ...extraKpIds];
  final String unitId;

  /// 题型编码，渲染用（choice、judge、fill、order、match 或学科自定义）。
  final String kind;
  final String prompt;
  final List<String> options;

  /// 标准答案；多个元素按集合比较（顺序题把答案写成单个拼接串）。
  final List<String> answers;
  final String explanation;

  /// 是否属于考试优先池；null 时按 id 稳定哈希划分。
  final bool? examPool;
}

/// 知识点（取自各科 lesson-kp-map，由适配器转成统一形态）。
class ExamKnowledgePoint {
  const ExamKnowledgePoint({
    required this.kpId,
    required this.name,
    required this.lessonId,
    this.weight = 1,
    this.kpClass = ExamKpClass.a,
  });
  final String kpId;

  /// 缺省按 A（核心）处理，兼容没有分类的旧 spec。
  final ExamKpClass kpClass;
  final String name;

  /// 学习页跳转用的课编号。
  final String lessonId;
  final double weight;
}

class ExamUnit {
  const ExamUnit({
    required this.unitId,
    required this.title,
    required this.points,
  });
  final String unitId;
  final String title;
  final List<ExamKnowledgePoint> points;
}

/// 数值默认值，数据可逐项覆盖。
class ExamDefaults {
  const ExamDefaults({
    this.unitCount = 20,
    this.midtermCount = 30,
    this.finalCount = 40,
    this.unitMinutes = 25,
    this.midtermMinutes = 40,
    this.finalMinutes = 60,
    this.poolShare = 0.5,
    this.poolFraction = 0.3,
    this.excludeRecent = 3,
    this.passScore = 60,
    this.masterScore = 80,
    this.wrongBoost = 1.5,
    this.finalSecondHalfShare = 0.6,
  });

  final int unitCount, midtermCount, finalCount;
  final int unitMinutes, midtermMinutes, finalMinutes;
  final double poolShare, poolFraction;
  final int excludeRecent;
  final int passScore, masterScore;
  final double wrongBoost, finalSecondHalfShare;

  int count(ExamKind k) => switch (k) {
        ExamKind.unit => unitCount,
        ExamKind.midterm => midtermCount,
        ExamKind.final_ => finalCount,
      };
  int minutes(ExamKind k) => switch (k) {
        ExamKind.unit => unitMinutes,
        ExamKind.midterm => midtermMinutes,
        ExamKind.final_ => finalMinutes,
      };
}

class ExamSpec {
  const ExamSpec({
    required this.editionId,
    required this.volume,
    required this.units,
    required this.midtermUnitIds,
    this.defaults = const ExamDefaults(),
  });
  final String editionId;
  final String volume;
  final List<ExamUnit> units;
  final List<String> midtermUnitIds;
  final ExamDefaults defaults;

  /// 册标识（版本＋册），用于成绩存储隔离；如 pep-g3a。
  String get bookId => '${editionId.toLowerCase()}-${volume.toLowerCase()}'
      .replaceAll(RegExp(r'[^a-z0-9._-]'), '-');

  ExamUnit? unit(String id) {
    for (final u in units) {
      if (u.unitId == id) return u;
    }
    return null;
  }

  /// 范围内的单元（按册内顺序）。
  List<ExamUnit> unitsIn(ExamScope s) => switch (s.kind) {
        ExamKind.unit => [if (unit(s.unitId!) != null) unit(s.unitId!)!],
        ExamKind.midterm =>
          units.where((u) => midtermUnitIds.contains(u.unitId)).toList(),
        ExamKind.final_ => units,
      };
}

/// 一张卷子。
class ExamPaper {
  const ExamPaper({
    required this.scope,
    required this.seed,
    required this.questions,
    required this.points,
    required this.shortfalls,
    required this.poolShare,
    this.part = 0,
    this.partCount = 1,
  });
  final ExamScope scope;

  /// 核心点放不下的单元分上、下（多）次考：本卷是第 [part]+1 部分，共 [partCount] 部分。
  final int part, partCount;
  final int seed;
  final List<ExamQuestion> questions;

  /// 与 [questions] 对应的每题分值，总和恒 100。
  final List<int> points;

  /// 题库不足、没配满的知识点 → 缺几题。
  final Map<String, int> shortfalls;

  /// 本卷来自考试优先池的题占比。
  final double poolShare;
}

/// 开放状态。
class ExamReadiness {
  const ExamReadiness({
    required this.ready,
    required this.remainingLessons,
    this.unlockAll = false,
  });
  final bool ready;
  final int remainingLessons;
  final bool unlockAll;

  /// 恒为真：没到条件也可以「先试试」。
  bool get canEnter => true;
}

/// 评级。
enum ExamLevel { again, pass, mastered }
