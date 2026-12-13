import 'dart:convert';

import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'mastery.dart';

/// 语文成长记录（全面自评 2026-12-13）：把入口收到的作答按「单元·步骤」累计，
/// 用 [ChineseMastery]（chinese.json / chinese-xp.json）判定星级与经验。
///
/// 题目数据尚未逐题标注知识点编号（docs/data 中的 k 编号未进入 assets），
/// 因此暂以「单元·步骤」为统计单位；改为逐知识点统计时只需换 [keyFor]。
class ChineseGrowth {
  ChineseGrowth({Map<String, KnowledgeState>? states, this.totalXp = 0})
      : states = states ?? {};

  final Map<String, KnowledgeState> states;
  int totalXp;

  static String keyFor(int unit, String step) => 'u$unit.$step';

  /// 运用类步骤（chinese.json 的 application）：句中选词、举一反三、阅读选择。
  static const Set<String> applicationSteps = {'sentence', 'transfer', 'reading'};

  /// 记一次作答，返回新得经验。
  int record(ChineseMastery m, int unit, String step, bool correct) {
    final key = keyFor(unit, step);
    final u = m.recordAnswer(
      states[key] ?? const KnowledgeState(),
      AnswerRecord(correct: correct, application: applicationSteps.contains(step)),
    );
    states[key] = u.state;
    totalXp += u.xpGained;
    return u.xpGained;
  }

  int starsOf(int unit, String step) => states[keyFor(unit, step)]?.stars ?? 0;

  String toJson() => jsonEncode({
        'version': 1,
        'xp': totalXp,
        'states': {
          for (final e in states.entries)
            e.key: {
              'stars': e.value.stars,
              'answers': [
                for (final a in e.value.answers) [a.correct, a.application],
              ],
            },
        },
      });

  static ChineseGrowth? tryParse(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['version'] != 1) return null;
      final states = <String, KnowledgeState>{};
      for (final e in (m['states'] as Map<String, dynamic>).entries) {
        final v = e.value as Map<String, dynamic>;
        states[e.key] = KnowledgeState(
          stars: v['stars'] as int,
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
