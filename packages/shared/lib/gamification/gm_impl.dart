/// GM 内存实现（S-22-e）。
///
/// 依据 docs/architecture/shared/points-rules.md、badge-rules.md。
/// 积分与徽章规则由调用方注入，共通不写死任何数值或徽章名。
/// 经验与等级归学科（0022 第 3 条）：经验数值由注入的 [XpProvider] 提供，
/// 本类只按 `dedupeKey` 保证同一知识点同一层级的经验只给一次。
library gm_impl;

import '../core/core.dart';
import 'gm.dart';

/// 积分规则（points-rules §3）。数值（amount、dailyCap）由后台配置。
class PointRule {
  PointRule({
    required this.scope,
    required this.amount,
    this.minLevel = 1,
    this.dailyCap,
  }) {
    if (amount < 0) {
      throw ArgumentError.value(amount, 'amount', 'must not be negative');
    }
    if (dailyCap != null && dailyCap! < 0) {
      throw ArgumentError.value(dailyCap, 'dailyCap', 'must not be negative');
    }
  }

  final SubjectCode scope;
  final int amount;

  /// 学科提供的输入：掌握层级达到该值才计分。
  final int minLevel;

  /// 每个用户每个 UTC 日、每个学科的积分上限；为空表示不限。
  final int? dailyCap;
}

/// 徽章条件：只能引用掌握结果（badge-rules §3），由调用方注册。
typedef BadgeCondition = bool Function(MasteryChanged event);

/// 徽章规则（badge-rules §3）。`scope` 为空表示跨学科（cross）。
class BadgeRule {
  BadgeRule({
    required this.badgeCode,
    required this.displayName,
    required this.description,
    required this.condition,
    this.scope,
  }) {
    final prefix = scope?.wireName ?? 'cross';
    if (!RegExp(r'^[a-z0-9_]+\.[a-z0-9_]+$').hasMatch(badgeCode) ||
        !badgeCode.startsWith('$prefix.')) {
      throw ArgumentError.value(
          badgeCode, 'badgeCode', 'must be <scope>.<snake_case> with scope $prefix');
    }
  }

  final String badgeCode;
  final String displayName;
  final String description;
  final BadgeCondition condition;
  final SubjectCode? scope;
}

/// 学科提供的经验数值（经验规则留学科）。返回值须不为负。
typedef XpProvider = int Function(MasteryChanged event);

class InMemoryGM implements GM {
  InMemoryGM({
    List<PointRule> pointRules = const [],
    List<BadgeRule> badgeRules = const [],
    XpProvider? xpProvider,
  })  : _pointRules = List.unmodifiable(pointRules),
        _badgeRules = List.unmodifiable(badgeRules),
        _xpProvider = xpProvider {
    final codes = <String>{};
    for (final r in badgeRules) {
      if (!codes.add(r.badgeCode)) {
        throw ArgumentError.value(r.badgeCode, 'badgeRules', 'duplicate badgeCode');
      }
    }
  }

  final List<PointRule> _pointRules;
  final List<BadgeRule> _badgeRules;
  final XpProvider? _xpProvider;

  final _results = <String, GameResult>{};
  final _xpKeys = <(UserId, SubjectCode, String, int)>{};
  final _xp = <UserId, Map<SubjectCode, int>>{};
  // 积分流水（points-rules §4）：余额 = 流水合计。
  final _ledger = <_PointEntry>[];
  final _badges = <UserId, Map<String, Badge>>{};
  final _badgeSubject = <String, SubjectCode?>{};

  @override
  Future<GameResult> consume(MasteryChanged event) async {
    if (_results.containsKey(event.eventId)) {
      return GameResult(eventId: event.eventId, duplicate: true);
    }

    var xpGained = 0;
    if (_xpKeys.add(event.dedupeKey)) {
      xpGained = _xpProvider?.call(event) ?? 0;
      if (xpGained < 0) {
        _xpKeys.remove(event.dedupeKey);
        throw StateError('xpProvider returned a negative value');
      }
      if (xpGained > 0) {
        final bySubject = _xp.putIfAbsent(event.userId, () => {});
        bySubject[event.subject] = (bySubject[event.subject] ?? 0) + xpGained;
      }
    }

    final pointsGained = _grantPoints(event);
    final newBadges = _grantBadges(event);

    final result = GameResult(
      eventId: event.eventId,
      duplicate: false,
      xpGained: xpGained,
      pointsGained: pointsGained,
      newBadges: newBadges,
    );
    _results[event.eventId] = result;
    return result;
  }

  int _grantPoints(MasteryChanged event) {
    var total = 0;
    for (final rule in _pointRules) {
      if (rule.scope != event.subject || event.level < rule.minLevel) continue;
      var amount = rule.amount;
      final cap = rule.dailyCap;
      if (cap != null) {
        final used = _ledger
            .where((e) =>
                e.userId == event.userId &&
                e.scope == rule.scope &&
                _sameUtcDay(e.grantedAt, event.achievedAt))
            .fold<int>(0, (s, e) => s + e.amount);
        final left = cap - used - total;
        amount = amount > left ? (left < 0 ? 0 : left) : amount;
      }
      if (amount > 0) total += amount;
    }
    if (total > 0) {
      _ledger.add(_PointEntry(
        userId: event.userId,
        eventId: event.eventId,
        scope: event.subject,
        amount: total,
        grantedAt: event.achievedAt,
      ));
    }
    return total;
  }

  List<Badge> _grantBadges(MasteryChanged event) {
    final granted = <Badge>[];
    final owned = _badges.putIfAbsent(event.userId, () => {});
    for (final rule in _badgeRules) {
      if (rule.scope != null && rule.scope != event.subject) continue;
      if (owned.containsKey(rule.badgeCode)) continue; // (userId, badgeCode) 唯一
      if (!rule.condition(event)) continue;
      final badge = Badge(
        badgeCode: rule.badgeCode,
        displayName: rule.displayName,
        description: rule.description,
        grantedAt: event.achievedAt,
      );
      owned[rule.badgeCode] = badge;
      _badgeSubject[rule.badgeCode] = rule.scope;
      granted.add(badge);
    }
    return granted;
  }

  @override
  Future<Progress> getProgress(UserId userId, {ProgressScope? scope}) async {
    final s = scope ?? const ProgressScope.global();
    final subject = s.subject;
    final xpMap = _xp[userId] ?? const <SubjectCode, int>{};
    final xp = subject == null
        ? xpMap.values.fold<int>(0, (a, b) => a + b)
        : (xpMap[subject] ?? 0);
    final points = _ledger
        .where((e) => e.userId == userId && (subject == null || e.scope == subject))
        .fold<int>(0, (a, e) => a + e.amount);
    final owned = _badges[userId] ?? const <String, Badge>{};
    final badgeCount = subject == null
        ? owned.length
        : owned.keys.where((c) => _badgeSubject[c] == subject).length;
    return Progress(
      userId: userId,
      scope: s,
      xp: xp,
      points: points,
      badgeCount: badgeCount,
    );
  }

  @override
  Future<List<Badge>> listBadges(UserId userId) async {
    final list = (_badges[userId] ?? const <String, Badge>{}).values.toList();
    list.sort((a, b) => a.grantedAt.compareTo(b.grantedAt));
    return list;
  }

  static bool _sameUtcDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _PointEntry {
  _PointEntry({
    required this.userId,
    required this.eventId,
    required this.scope,
    required this.amount,
    required this.grantedAt,
  });

  final UserId userId;
  final String eventId;
  final SubjectCode scope;
  final int amount;
  final DateTime grantedAt;
}
