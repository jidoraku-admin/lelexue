import 'dart:convert';

import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'knowledge_map.dart';
import 'mastery.dart';

/// 语文成长记录：把入口收到的作答按**知识点**累计（CH-60-c），
/// 用 [ChineseMastery]（chinese.json / chinese-xp.json）判定星级与经验。
/// 知识点编号来自 [ChineseKnowledgeMap]；旧版（version 1）按「单元·步骤」累计的记录
/// 仍可读取，其键不再被新作答命中。
class ChineseGrowth {
  ChineseGrowth({Map<String, KnowledgeState>? states, this.totalXp = 0})
    : states = states ?? {};

  final Map<String, KnowledgeState> states;
  int totalXp;

  /// 运用类步骤（chinese.json 的 application）：句中选词、举一反三、阅读选择。
  static const Set<String> applicationSteps = {
    'sentence',
    'transfer',
    'reading',
  };

  /// 记一次作答到知识点 [kp]，返回判定结果（新星级供发布掌握事件）。
  MasteryUpdate record(ChineseMastery m, String kp, String step, bool correct) {
    final u = m.recordAnswer(
      states[kp] ?? const KnowledgeState(),
      AnswerRecord(
        correct: correct,
        application: applicationSteps.contains(step),
      ),
    );
    states[kp] = u.state;
    totalXp += u.xpGained;
    return u;
  }

  /// CH-205（总监决定）：做完一个练习步骤即给知识点 [kp] 1★（已有 ≥1★ 不变，不改 2★、3★ 门槛）。
  /// 经验按 1★ 首次达到计一次，新星级交给调用方上报掌握事件。
  MasteryUpdate grantFirstStar(ChineseMastery m, String kp) {
    final s = states[kp] ?? const KnowledgeState();
    if (s.stars >= 1) {
      return MasteryUpdate(state: s, newStars: const [], xpGained: 0);
    }
    final xp = m.xpPerStar[1] ?? 0;
    final u = MasteryUpdate(
      state: s.copyWith(stars: 1),
      newStars: const [1],
      xpGained: xp,
    );
    states[kp] = u.state;
    totalXp += xp;
    return u;
  }

  /// 步骤星级 = 该步骤全部知识点中最低的星级（未作答的知识点按 0 星）。
  int starsOf(ChineseKnowledgeMap map, int unit, String step) {
    var min = 99;
    for (final kp in map.kpsOf(unit, step)) {
      final s = states[kp]?.stars ?? 0;
      if (s < min) min = s;
    }
    return min == 99 ? 0 : min;
  }

  /// 复习结算（3★ 间隔复习通过，CH-60-d）：交 [ChineseMastery.recordReview] 判定并累计经验。
  MasteryUpdate recordReview(
    ChineseMastery m,
    String kp, {
    required bool passed,
    required DateTime at,
  }) {
    final u = m.recordReview(
      states[kp] ?? const KnowledgeState(),
      passed: passed,
      at: at,
    );
    states[kp] = u.state;
    totalXp += u.xpGained;
    return u;
  }

  String toJson() => jsonEncode({
    'version': 2,
    'xp': totalXp,
    'states': {
      for (final e in states.entries)
        e.key: {
          'stars': e.value.stars,
          'reviews': [
            for (final t in e.value.reviewPassTimes) t.toIso8601String(),
          ],
          'answers': [
            for (final a in e.value.answers) [a.correct, a.application],
          ],
        },
    },
  });

  static ChineseGrowth? tryParse(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['version'] != 1 && m['version'] != 2) return null;
      final states = <String, KnowledgeState>{};
      for (final e in (m['states'] as Map<String, dynamic>).entries) {
        final v = e.value as Map<String, dynamic>;
        states[e.key] = KnowledgeState(
          stars: v['stars'] as int,
          reviewPassTimes: [
            for (final t in (v['reviews'] as List? ?? const []))
              DateTime.parse(t as String).toUtc(),
          ],
          answers: [
            for (final a in v['answers'] as List)
              AnswerRecord(
                correct: (a as List)[0] as bool,
                application: a[1] as bool,
              ),
          ],
        );
      }
      return ChineseGrowth(states: states, totalXp: m['xp'] as int);
    } catch (_) {
      return null;
    }
  }
}

/// 按 UserId 读写成长记录；读写失败不阻塞学习。
class ChineseGrowthRepository {
  ChineseGrowthRepository(this._storage, {required this.userId});

  final ProgressStorage _storage;
  final UserId userId;

  ProgressKey get _key => ProgressKey(
    subject: SubjectCode.chinese,
    userId: userId,
    scope: 'growth',
  );

  Future<ChineseGrowth> load() async {
    try {
      final raw = await _storage.read(_key);
      return (raw == null ? null : ChineseGrowth.tryParse(raw)) ??
          ChineseGrowth();
    } catch (_) {
      return ChineseGrowth();
    }
  }

  Future<void> save(ChineseGrowth g) async {
    try {
      await _storage.write(_key, g.toJson());
    } catch (_) {}
  }
}
