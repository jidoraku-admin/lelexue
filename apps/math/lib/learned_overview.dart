/// 数学接入五科统一「学会了／待加强」一页（MA-131，S-75-a 契约，决定 0094）。
///
/// 学会了 = 已发放 2★ 的知识点个数；再玩一次更牢 = 已发放 1★、还没到 2★ 的课
/// （同一课只列一次，名称取课名，不显示编码）。名称取内容包，查不到名称的不列。
/// 不含个人信息、排名、分数；直达路由为数学入口（hub 暂无单课路由）。
library;

import 'package:shared/core/core.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'growth_export.dart';
import 'progress/math_progress.dart';
import 'progress/progress_scope.dart';

const String mathLessonRoute = '/subjects/math';

/// 由已发放键（`知识点|级别`）与名称表算出数学的「学会了／再玩一次更牢」。纯函数。
SubjectLearned buildMathLearned({
  required Set<String> awarded,
  required Map<String, String> names,
  String route = mathLessonRoute,
}) {
  var learned = 0;
  final seenTitles = <String>{};
  final replay = <ReplayItem>[];
  final ids = names.keys.toList()..sort();
  for (final id in ids) {
    if (awarded.contains('$id|2')) {
      learned++;
    } else if (awarded.contains('$id|1')) {
      final title = names[id]!;
      if (seenTitles.add(title)) {
        replay.add(ReplayItem(id: id, title: title, lessonRoute: route));
      }
    }
  }
  return SubjectLearned(
    subject: SubjectCode.math,
    learnedCount: learned,
    replay: replay,
  );
}

class MathLearnedProvider implements LearnedOverviewProvider {
  MathLearnedProvider({
    this.userId,
    this.storage,
    this.scope = const MathProgressScope.legacy(),
    this.namesLoader,
  });

  /// 当前登录孩子的本机用户编号；[load] 的 studentId 优先。
  final String? userId;
  final ProgressStorage? storage;
  final MathProgressScope scope;

  /// 知识点完整编号 → 名称；默认读当前内容包。
  final Map<String, String> Function()? namesLoader;

  @override
  SubjectCode get subject => SubjectCode.math;

  @override
  Future<SubjectLearned> load({String? studentId}) async {
    final uid = (studentId ?? userId ?? '').trim();
    if (uid.isEmpty) {
      return SubjectLearned(subject: SubjectCode.math, learnedCount: 0);
    }
    final names = (namesLoader ?? mathKnowledgePointNames)();
    final store = storage ?? ProgressStorageHolder.current;
    final progress = await MathProgressRepository(
      store,
      userId: UserId(uid),
      scope: scope,
    ).load();
    return buildMathLearned(awarded: progress.awarded, names: names);
  }
}
