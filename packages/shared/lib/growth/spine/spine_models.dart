/// 成长主线的成果、发放与读取结果模型（S-63-a，growth-spine.md §2.2、§4.2、§6.4）。
library spine_models;

import '../../core/core.dart';
import 'spine_validator.dart' show personalInfoKeys;

/// 成果只有四种，不为某个游戏新增类型（§4.2）。
enum AchievementKind {
  mastery,
  unitExam,
  volumeFinal,
  material;

  static AchievementKind fromName(String s) =>
      AchievementKind.values.firstWhere((k) => k.name == s, orElse: () => throw ArgumentError.value(s, 'kind'));
}

/// 游戏与考场向主线报的成果。[achievementId] 为幂等键。
class Achievement {
  Achievement({
    required this.achievementId,
    required this.userId,
    required this.subject,
    required this.kind,
    required this.refId,
    required this.achievedAt,
    this.detail = const {},
  }) {
    if (achievementId.trim().isEmpty) throw ArgumentError.value(achievementId, 'achievementId', 'must not be empty');
    if (refId.trim().isEmpty) throw ArgumentError.value(refId, 'refId', 'must not be empty');
    if (!achievedAt.isUtc) throw ArgumentError.value(achievedAt, 'achievedAt', 'must be UTC');
    for (final k in detail.keys) {
      if (personalInfoKeys.contains(k.toLowerCase())) {
        throw ArgumentError.value(k, 'detail', 'detail 不得含个人信息（0006）');
      }
    }
  }

  final String achievementId;
  final UserId userId;
  final SubjectCode subject;
  final AchievementKind kind;

  /// knowledgePointId / unitId / volumeId / materialId。
  final String refId;
  final DateTime achievedAt;

  /// 如 mastery 的 `level`、unitExam 的 `attempt`、`correct`、`total`。不得放个人信息。
  final Map<String, Object?> detail;
}

/// 物件账里的一条发放记录。
class Grant {
  const Grant({required this.grantId, required this.type, required this.refId, required this.at, this.level});

  factory Grant.fromJson(Map<String, Object?> j) => Grant(
        grantId: j['grantId'] as String,
        type: j['type'] as String,
        refId: j['refId'] as String,
        at: DateTime.parse(j['at'] as String),
        level: j['level'] as int?,
      );

  final String grantId;

  /// gear | codexPage | codexBook | belt | honor | unlock | certificate | avatarUnlock
  final String type;
  final String refId;
  final DateTime at;

  /// 仅装备：已得最高档位。
  final int? level;

  Grant withLevel(int level, DateTime at) =>
      Grant(grantId: grantId, type: type, refId: refId, at: at, level: level);

  Map<String, Object?> toJson() => {
        'grantId': grantId,
        'type': type,
        'refId': refId,
        'at': at.toUtc().toIso8601String(),
        if (level != null) 'level': level,
      };
}

/// 段位账一条：同 `(subject, volumeId, segmentNo)` 唯一。
class SegmentGrant {
  const SegmentGrant({
    required this.subject,
    required this.volumeId,
    required this.titleId,
    required this.segmentNo,
    required this.beltGrantId,
  });

  factory SegmentGrant.fromJson(Map<String, Object?> j) => SegmentGrant(
        subject: SubjectCode.fromWire(j['subject'] as String),
        volumeId: j['volumeId'] as String,
        titleId: j['titleId'] as String,
        segmentNo: j['segmentNo'] as int,
        beltGrantId: j['beltGrantId'] as String,
      );

  final SubjectCode subject;
  final String volumeId;
  final String titleId;
  final int segmentNo;
  final String beltGrantId;

  Map<String, Object?> toJson() => {
        'subject': subject.wireName,
        'volumeId': volumeId,
        'titleId': titleId,
        'segmentNo': segmentNo,
        'beltGrantId': beltGrantId,
      };
}

/// 称号变化。[firstTimeInTitle] 为真时客户端演出入学仪式（换学府、换束带）。
class RankChange {
  const RankChange({
    required this.subject,
    required this.fromTitleId,
    required this.toTitleId,
    required this.segmentsAdded,
    required this.firstTimeInTitle,
  });

  final SubjectCode subject;
  final String? fromTitleId;
  final String toTitleId;
  final int segmentsAdded;
  final bool firstTimeInTitle;
}

/// 报告结果。[duplicate] 为真时不含任何增量。
class GrowthOutcome {
  const GrowthOutcome({
    required this.achievementId,
    required this.duplicate,
    this.newGrants = const [],
    this.newSegments = const [],
    this.rankChange,
    this.powerAdded = 0,
  });

  const GrowthOutcome.duplicate(String id) : this(achievementId: id, duplicate: true);

  final String achievementId;
  final bool duplicate;
  final List<Grant> newGrants;
  final List<SegmentGrant> newSegments;
  final RankChange? rankChange;

  /// 本次增加的册内功力。
  final int powerAdded;
}

/// 段位读取结果。[titleId] 为空表示尚未得段（显示「入学」徽）。
class RankState {
  const RankState({required this.subject, required this.totalSegments, required this.titleId, required this.segmentsInTitle});

  /// 为空表示五科综合。
  final SubjectCode? subject;

  /// 累计段数（`LevelBadge.level` 取此值，≥1 才调用）。
  final int totalSegments;
  final String? titleId;

  /// 该称号下累计的段数（综合时等于 [totalSegments]）。
  final int segmentsInTitle;
}

/// 册内修为（`XpBar(current, total, '本册修为')`）。
class VolumeProgress {
  const VolumeProgress(this.current, this.total);
  final int current;
  final int total;
}

/// 背包：装备/招式、材料、古籍页、秘籍，另含束带与荣誉。
class Backpack {
  const Backpack({
    required this.gear,
    required this.materials,
    required this.codexPages,
    required this.codexBooks,
    required this.belts,
    required this.honors,
  });

  final List<Grant> gear;
  final Map<String, int> materials;
  final List<Grant> codexPages;
  final List<Grant> codexBooks;
  final List<Grant> belts;
  final List<Grant> honors;
}

/// 成长主线接口：游戏只做两件事——报成果（[report]）与读能力（[abilities]）。
///
/// 接口里没有任何删除/收回/扣减/重置入口（0081）。
abstract interface class GrowthSpine {
  Future<GrowthOutcome> report(Achievement a);
  Future<Set<String>> abilities(UserId userId, SubjectCode subject);
  Future<Backpack> backpack(UserId userId, {SubjectCode? subject});
  Future<RankState> rank(UserId userId, {SubjectCode? subject});
  Future<Set<String>> unlocked(UserId userId, SubjectCode subject);
}
