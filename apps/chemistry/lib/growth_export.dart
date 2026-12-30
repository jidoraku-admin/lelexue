import 'package:shared/core/core.dart';
import 'package:shared/growth/lesson_index.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'config.dart';
import 'content/chemistry_catalog.dart';
import 'learn/learn_progress.dart';
import 'scoring/chemistry_scoring.dart';
import 'scoring/progress_repository.dart';
import 'scoring/review_schedule.dart';

/// 成长一页导出（C-IN-30，docs/architecture/shared/growth-page.md §2、S-51-b）。
///
/// 供 hub 成长一页注入使用。三项都来自本科自己的数据：
/// 目录（chemistry_catalog.json，由 [loadChemistryCatalog] 装入）与本科复习调度记录。
/// 不硬编码名称，不新增个人信息，不改其他目录。

/// 知识点名称表：完整 knowledgePointId → 名称。
///
/// 从当前目录读取；名称为空白的知识点不导出（成长页找不到名称时不显示该条）。
Map<String, String> chemistryKnowledgePointNames({ChemistryCatalog? catalog}) {
  final c = catalog ?? chemistryCatalog;
  return {
    for (final k in c.knowledgePoints)
      if (k.title.trim().isNotEmpty) c.fullId(k.id): k.title,
  };
}

/// 已上线知识点总数（目录清单里的知识点数），作为各科总进度的分母。
int chemistryPublishedKnowledgePointCount({ChemistryCatalog? catalog}) =>
    (catalog ?? chemistryCatalog).knowledgePoints.length;

/// 今日待复习数：本科已到期、未通过复习、3★ 未掌握的知识点个数。
///
/// 只读本科存储里该用户的进度（间隔复习调度见 scoring/review_schedule.dart）；
/// 没有进度记录、复习间隔未配置（3★ 未启用）或 [userId] 为空时返回 0。
/// [storage]、[now]、[interval] 供测试注入，默认取运行时存储、当前时间与学科配置。
Future<int> dueCount(
  String userId, {
  ProgressStorage? storage,
  DateTime? now,
  Duration? interval,
  ChemistryCatalog? catalog,
}) async {
  if (userId.trim().isEmpty) return 0;
  final effective = interval ?? chemistryReviewInterval;
  final scoring = ChemistryScoring(
    userId: UserId(userId),
    reviewInterval: effective,
  );
  final repo = ChemistryProgressRepository(
    storage: storage ?? ProgressStorageHolder.current,
    userId: UserId(userId),
  );
  if (!await repo.load(scoring)) return 0;
  final at = now ?? DateTime.now();
  final c = catalog ?? chemistryCatalog;
  var n = 0;
  for (final k in c.knowledgePoints) {
    final kp = c.fullId(k.id);
    final twoStarAt = scoring.twoStarAchievedAt(kp);
    if (twoStarAt == null) continue;
    if (scoring.isReviewPassed(kp) || scoring.isMastered(kp, 3)) continue;
    if (isReviewDue(twoStarAt: twoStarAt, interval: effective, now: at)) n++;
  }
  return n;
}

/// 本册课表：目录里的每一项课（课题、实验活动、跨学科实践），单元号取自课 id（u03.l2 → 3），
/// 课序号按目录里在本单元内的先后排；每课挂目录里写的知识点（完整编号）。
List<LessonRef> chemistryLessonRefs({ChemistryCatalog? catalog}) {
  final c = catalog ?? chemistryCatalog;
  final perUnit = <int, int>{};
  return [
    for (final l in c.lessons)
      () {
        final u = ChemistryCatalog.unitOf(l.id);
        final n = (perUnit[u] ?? 0) + 1;
        perUnit[u] = n;
        return LessonRef(
          unitNo: u,
          lessonNo: n,
          name: l.title,
          kpIds: [for (final k in l.points) c.fullId(k)],
        );
      }(),
  ];
}

/// 本机已「学」完的课（键 `单元-课`）：与课页「学」同源（学习关进度里的已学课）。
Future<Set<String>> chemistryLearnedLessonKeys(
  String userId, {
  ProgressStorage? storage,
  ChemistryCatalog? catalog,
}) async {
  if (userId.trim().isEmpty) return const {};
  final c = catalog ?? chemistryCatalog;
  final progress = LearnProgress(
    storage: storage ?? ProgressStorageHolder.current,
    userId: UserId(userId),
  );
  await progress.load();
  final perUnit = <int, int>{};
  final out = <String>{};
  for (final l in c.lessons) {
    final u = ChemistryCatalog.unitOf(l.id);
    final n = (perUnit[u] ?? 0) + 1;
    perUnit[u] = n;
    if (progress.isLearned(l.id)) out.add(LessonRef.lessonKey(u, n));
  }
  return out;
}
