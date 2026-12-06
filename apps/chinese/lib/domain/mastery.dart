/// 语文经验、等级与掌握判定（CH-15-c，决定 0022 第 3 条）。
///
/// 规则来自 `mastery-rules/chinese.json`（星级）与 `chinese-xp.json`（经验），
/// 均由调用方读出后以 Map 传入，本文件不读文件、不依赖界面。
/// 经验只来自「知识点首次达到某星级」；时长、登录、重复刷题不得经验。
/// 徽章与积分由共通提供（0027），此处只返回新达到的星级供上报。
library;

/// 一次答题记录。[application] 为运用类题（句中选词、举一反三、阅读选择）。
class AnswerRecord {
  const AnswerRecord({required this.correct, this.application = false});
  final bool correct;
  final bool application;
}

/// 单条星级规则（对应 chinese.json 的一行）。
class StarRule {
  const StarRule({
    required this.level,
    required this.applicationOnly,
    required this.threshold,
    required this.minCount,
    required this.recentOnly,
    required this.spacedReview,
    required this.reviewGapDays,
  });

  factory StarRule.fromJson(Map<String, dynamic> j) => StarRule(
        level: j['level'] as int,
        applicationOnly: j['itemType'] == 'application',
        threshold: (j['threshold'] as num?)?.toDouble(),
        minCount: j['minCount'] as int,
        recentOnly: j['window'] == 'attempt',
        spacedReview: j['metric'] == 'spaced_review_pass',
        reviewGapDays: (j['reviewGapDays'] as int?) ?? 0,
      );

  final int level;
  final bool applicationOnly;
  final double? threshold;
  final int minCount;

  /// true：只看最近 [minCount] 题；false：全部答题。
  final bool recentOnly;
  final bool spacedReview;
  final int reviewGapDays;
}

/// 一个知识点的累计状态。星级只升不降。
class KnowledgeState {
  const KnowledgeState({
    this.answers = const [],
    this.reviewPassTimes = const [],
    this.stars = 0,
  });

  final List<AnswerRecord> answers;

  /// 已计入的复习通过时间（UTC），相邻两次间隔须 ≥ reviewGapDays。
  final List<DateTime> reviewPassTimes;
  final int stars;

  KnowledgeState copyWith({
    List<AnswerRecord>? answers,
    List<DateTime>? reviewPassTimes,
    int? stars,
  }) =>
      KnowledgeState(
        answers: answers ?? this.answers,
        reviewPassTimes: reviewPassTimes ?? this.reviewPassTimes,
        stars: stars ?? this.stars,
      );
}

/// 一次更新的结果。
class MasteryUpdate {
  const MasteryUpdate({
    required this.state,
    required this.newStars,
    required this.xpGained,
  });
  final KnowledgeState state;

  /// 本次新达到的星级（升序）；供上报共通徽章/积分。
  final List<int> newStars;
  final int xpGained;
}

class ChineseMastery {
  ChineseMastery({
    required List<StarRule> rules,
    required Map<int, int> xpPerStar,
    required List<int> levelThresholds,
  })  : rules = List.unmodifiable(
            ([...rules]..sort((a, b) => a.level - b.level))),
        xpPerStar = Map.unmodifiable(xpPerStar),
        levelThresholds = List.unmodifiable(levelThresholds);

  /// [rulesJson] 为 chinese.json 解码结果，[xpJson] 为 chinese-xp.json 解码结果。
  factory ChineseMastery.fromJson(
      Map<String, dynamic> rulesJson, Map<String, dynamic> xpJson) {
    final xp = xpJson['xp'] as Map<String, dynamic>;
    return ChineseMastery(
      rules: (rulesJson['rules'] as List)
          .map((e) => StarRule.fromJson(e as Map<String, dynamic>))
          .toList(),
      xpPerStar: {
        for (final e in (xp['perStarFirstReached'] as Map).entries)
          int.parse(e.key as String): e.value as int,
      },
      levelThresholds: (xp['levelThresholds'] as List).cast<int>(),
    );
  }

  final List<StarRule> rules;
  final Map<int, int> xpPerStar;
  final List<int> levelThresholds;

  /// 记录一次答题并判定。星级逐级判定：低星未达时不会判高星。
  MasteryUpdate recordAnswer(KnowledgeState s, AnswerRecord a) =>
      _settle(s.copyWith(answers: [...s.answers, a]), s.stars);

  /// 记录一次复习结果。未通过不计次、不扣星；通过但距上次计入不足间隔也不计次。
  MasteryUpdate recordReview(KnowledgeState s,
      {required bool passed, required DateTime at}) {
    final unchanged = MasteryUpdate(state: s, newStars: const [], xpGained: 0);
    if (!passed) return unchanged;
    final t = at.toUtc();
    final gaps = rules.where((r) => r.spacedReview).map((r) => r.reviewGapDays);
    final minGap = Duration(days: gaps.isEmpty ? 0 : gaps.first);
    if (s.reviewPassTimes.isNotEmpty &&
        t.difference(s.reviewPassTimes.last) < minGap) {
      return unchanged;
    }
    return _settle(
        s.copyWith(reviewPassTimes: [...s.reviewPassTimes, t]), s.stars);
  }

  MasteryUpdate _settle(KnowledgeState s, int before) {
    var stars = before;
    final fresh = <int>[];
    for (final r in rules) {
      if (r.level <= stars) continue;
      if (r.level != stars + 1 || !_met(r, s)) break;
      stars = r.level;
      fresh.add(r.level);
    }
    final xp = fresh.fold<int>(0, (sum, l) => sum + (xpPerStar[l] ?? 0));
    return MasteryUpdate(
        state: s.copyWith(stars: stars), newStars: fresh, xpGained: xp);
  }

  bool _met(StarRule r, KnowledgeState s) {
    if (r.spacedReview) return s.reviewPassTimes.length >= r.minCount;
    var xs = r.applicationOnly
        ? s.answers.where((a) => a.application).toList()
        : s.answers;
    if (xs.length < r.minCount) return false;
    if (r.recentOnly) xs = xs.sublist(xs.length - r.minCount);
    final right = xs.where((a) => a.correct).length;
    return right / xs.length >= (r.threshold ?? 1);
  }

  /// 累计经验对应等级（Lv1 起；超过最高门槛则取最高级）。
  int levelFor(int totalXp) {
    var lv = 1;
    for (var i = 0; i < levelThresholds.length; i++) {
      if (totalXp >= levelThresholds[i]) lv = i + 1;
    }
    return lv;
  }

  /// 距下一级还差的经验；已满级返回 null。
  int? xpToNextLevel(int totalXp) {
    final lv = levelFor(totalXp);
    return lv >= levelThresholds.length ? null : levelThresholds[lv] - totalXp;
  }
}
