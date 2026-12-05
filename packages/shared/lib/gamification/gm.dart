/// 共享游戏化 GM 接口定义（S-22-d）。
///
/// 依据 docs/architecture/shared/gamification.md §6、badge-rules.md、points-rules.md。
/// 本文件只定义接口与数据结构，不含实现。不含 `GM.redeem`（不在 S-22-d 范围）。
library gm;

import '../core/core.dart';

/// 进度范围：全局，或某一学科。
class ProgressScope {
  const ProgressScope.global() : subject = null;
  const ProgressScope.subject(SubjectCode this.subject);

  /// 为空表示全局。
  final SubjectCode? subject;

  bool get isGlobal => subject == null;

  @override
  bool operator ==(Object other) =>
      other is ProgressScope && other.subject == subject;

  @override
  int get hashCode => subject.hashCode;
}

/// 已授予的徽章。授予键为 (userId, badgeCode)，唯一（badge-rules §4）。
class Badge {
  Badge({
    required this.badgeCode,
    required this.displayName,
    required this.description,
    required this.grantedAt,
  }) {
    if (badgeCode.trim().isEmpty) {
      throw ArgumentError.value(badgeCode, 'badgeCode', 'must not be empty');
    }
    if (!grantedAt.isUtc) {
      throw ArgumentError.value(grantedAt, 'grantedAt', 'must be UTC');
    }
  }

  /// 全局唯一，如 "english.boss_first_pass"。
  final String badgeCode;
  final String displayName;
  final String description;
  final DateTime grantedAt;
}

/// 学习进度汇总。经验、等级由学科负责，积分由共通计算；此处只汇总展示数据。
class Progress {
  Progress({
    required this.userId,
    required this.scope,
    required this.xp,
    required this.points,
    required this.badgeCount,
  }) {
    if (xp < 0 || points < 0 || badgeCount < 0) {
      throw ArgumentError('xp, points and badgeCount must not be negative');
    }
  }

  final UserId userId;
  final ProgressScope scope;
  final int xp;
  final int points;
  final int badgeCount;
}

/// 一次 consume 的结果。重复事件的 [duplicate] 为 true，且不产生任何增量。
class GameResult {
  GameResult({
    required this.eventId,
    required this.duplicate,
    this.xpGained = 0,
    this.pointsGained = 0,
    this.newBadges = const [],
  }) {
    if (xpGained < 0 || pointsGained < 0) {
      throw ArgumentError('gains must not be negative');
    }
    if (duplicate &&
        (xpGained != 0 || pointsGained != 0 || newBadges.isNotEmpty)) {
      throw ArgumentError('duplicate result must carry no gains');
    }
  }

  final String eventId;
  final bool duplicate;
  final int xpGained;
  final int pointsGained;
  final List<Badge> newBadges;
}

/// 游戏化服务接口。
abstract class GM {
  /// 消费掌握度事件，幂等：同一 `eventId` 重复投递不重复计分；
  /// 同一 `dedupeKey` 的经验只给一次（gamification §3）。
  Future<GameResult> consume(MasteryChanged event);

  /// 查询进度。[scope] 缺省为全局。
  Future<Progress> getProgress(UserId userId, {ProgressScope? scope});

  /// 列出用户已获得的徽章。
  Future<List<Badge>> listBadges(UserId userId);
}
