/// 化学接入五科统一「学会了／待加强」一页（C-IN-102，S-75-a 契约，决定 0094）。
///
/// 学会了 = 已上线知识点中达到 2★ 的个数；再玩一次更牢 = 已到期还没复习的 2★ 知识点，
/// 加上拿到 1★ 但还没到 2★ 的。名称取目录，查不到名称的不列出（不显示编码）。
/// 不含个人信息、排名、分数；直达路由为化学入口（hub 暂无单课路由）。
library;

import 'package:shared/core/core.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'config.dart';
import 'content/chemistry_catalog.dart';
import 'growth_export.dart';
import 'scoring/chemistry_scoring.dart';
import 'scoring/progress_repository.dart';
import 'scoring/review_schedule.dart';

const String chemistryLessonRoute = '/subjects/chemistry';

/// 由计分记录算出化学的「学会了／再玩一次更牢」。纯函数，便于测试。
SubjectLearned buildChemistryLearned({
  required ChemistryScoring scoring,
  required Map<String, String> names,
  required DateTime now,
  required Duration? interval,
  String route = chemistryLessonRoute,
}) {
  var learned = 0;
  final replayIds = <String>[];
  for (final id in names.keys) {
    if (scoring.isMastered(id, 2)) {
      learned++;
      final at = scoring.twoStarAchievedAt(id);
      final done = scoring.isReviewPassed(id) || scoring.isMastered(id, 3);
      if (!done &&
          at != null &&
          interval != null &&
          isReviewDue(twoStarAt: at, interval: interval, now: now)) {
        replayIds.add(id);
      }
    } else if (scoring.isMastered(id, 1)) {
      replayIds.add(id);
    }
  }
  replayIds.sort();
  return SubjectLearned(
    subject: SubjectCode.chemistry,
    learnedCount: learned,
    replay: [
      for (final id in replayIds)
        ReplayItem(id: id, title: names[id]!, lessonRoute: route),
    ],
  );
}

class ChemistryLearnedProvider implements LearnedOverviewProvider {
  ChemistryLearnedProvider({
    this.userId,
    this.storage,
    this.catalog,
    this.interval,
    DateTime Function()? today,
  }) : _today = today ?? DateTime.now;

  final String? userId;
  final ProgressStorage? storage;
  final ChemistryCatalog? catalog;
  final Duration? interval;
  final DateTime Function() _today;

  @override
  SubjectCode get subject => SubjectCode.chemistry;

  @override
  Future<SubjectLearned> load({String? studentId}) async {
    final uid = (studentId ?? userId ?? '').trim();
    SubjectLearned empty() =>
        SubjectLearned(subject: SubjectCode.chemistry, learnedCount: 0);
    if (uid.isEmpty) return empty();
    final effective = interval ?? chemistryReviewInterval;
    final scoring = ChemistryScoring(
      userId: UserId(uid),
      reviewInterval: effective,
    );
    final repo = ChemistryProgressRepository(
      storage: storage ?? ProgressStorageHolder.current,
      userId: UserId(uid),
    );
    if (!await repo.load(scoring)) return empty();
    return buildChemistryLearned(
      scoring: scoring,
      names: chemistryKnowledgePointNames(catalog: catalog),
      now: _today(),
      interval: effective,
    );
  }
}
