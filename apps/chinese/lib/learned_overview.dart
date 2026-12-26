/// 语文接入五科统一「学会了／待加强」一页（CH-161，S-75-a 契约，决定 0094）。
///
/// 学会了 = 已上线知识点中达到 2★ 的个数；再玩一次更牢 = 今日到期复习的，
/// 加上作答过但还没到 2★ 的。名称取内容包课题，查不到名称的不列出（不显示编码）。
/// 不含个人信息、排名、分数；直达路由为语文入口（hub 暂无单课路由）。
library;

import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'domain/chinese_growth.dart';
import 'domain/review_book.dart';
import 'growth_export.dart';

const String chineseLessonRoute = '/subjects/chinese';

/// 由成长记录、名称表与到期复习集合算出语文的「学会了／再玩一次更牢」。纯函数，便于测试。
SubjectLearned buildChineseLearned({
  required ChineseGrowth growth,
  required Map<String, String> names,
  Set<String> dueIds = const {},
  String route = chineseLessonRoute,
}) {
  var learned = 0;
  final replayIds = <String>[];
  for (final id in names.keys) {
    final s = growth.states[id];
    final stars = s?.stars ?? 0;
    if (stars >= 2) {
      learned++;
      if (dueIds.contains(id)) replayIds.add(id);
    } else if (s != null && s.answers.isNotEmpty) {
      replayIds.add(id);
    }
  }
  replayIds.sort();
  return SubjectLearned(
    subject: SubjectCode.chinese,
    learnedCount: learned,
    replay: [
      for (final id in replayIds)
        ReplayItem(id: id, title: names[id]!, lessonRoute: route),
    ],
  );
}

class ChineseLearnedProvider implements LearnedOverviewProvider {
  ChineseLearnedProvider({
    this.userId,
    this.storage,
    this.exportLoader,
    DateTime Function()? today,
  }) : _today = today ?? DateTime.now;

  /// 当前登录孩子的本机用户编号；[load] 的 studentId 优先。
  final String? userId;
  final ProgressStorage? storage;
  final Future<ChineseGrowthExport> Function()? exportLoader;
  final DateTime Function() _today;

  @override
  SubjectCode get subject => SubjectCode.chinese;

  @override
  Future<SubjectLearned> load({String? studentId}) async {
    final export = await (exportLoader ?? loadChineseGrowthExport)();
    final uid = (studentId ?? userId ?? '').trim();
    if (uid.isEmpty) {
      return SubjectLearned(subject: SubjectCode.chinese, learnedCount: 0);
    }
    final store = storage ?? ProgressStorageHolder.current;
    final growth = await ChineseGrowthRepository(
      store,
      userId: UserId(uid),
    ).load();
    final book = await ChineseReviewBookRepository(
      store,
      userId: UserId(uid),
    ).load();
    final due = book.planToday(_today()).knowledgePointIds.toSet();
    return buildChineseLearned(
      growth: growth,
      names: export.knowledgePointNames,
      dueIds: due,
    );
  }
}
