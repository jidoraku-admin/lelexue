/// 物理接入五科统一「学会了／待加强」一页（PH-IN-103，S-75-a 契约，决定 0094）。
///
/// 学会了 = 已记录 2★ 的知识点个数；再玩一次更牢 = 今日到期复习的已学会知识点，
/// 加上只记录到 1★、还没到 2★ 的知识点。名称取内容包，查不到名称的不列（不显示编码）。
/// 不含个人信息、排名、分数；直达路由为物理入口（hub 暂无单课路由）。
library;

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared/core/core.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'data/knowledge_points.dart';
import 'growth/growth.dart';
import 'review/review_loader.dart';

const String physicsLessonRoute = '/subjects/physics';

/// 由成长记录、名称表与到期复习集合算出物理的「学会了／再玩一次更牢」。纯函数，便于测试。
SubjectLearned buildPhysicsLearned({
  required PhysicsGrowth growth,
  required Map<String, String> names,
  Set<String> dueIds = const {},
  String route = physicsLessonRoute,
}) {
  var learned = 0;
  final replayIds = <String>[];
  for (final id in names.keys) {
    if (growth.granted.contains('$id#2')) {
      learned++;
      if (dueIds.contains(id)) replayIds.add(id);
    } else if (growth.granted.contains('$id#1')) {
      replayIds.add(id);
    }
  }
  replayIds.sort();
  return SubjectLearned(
    subject: SubjectCode.physics,
    learnedCount: learned,
    replay: [
      for (final id in replayIds)
        ReplayItem(id: id, title: names[id]!, lessonRoute: route),
    ],
  );
}

class PhysicsLearnedProvider implements LearnedOverviewProvider {
  PhysicsLearnedProvider({
    this.userId,
    this.storage,
    this.namesLoader,
    DateTime Function()? today,
  }) : _today = today ?? DateTime.now;

  /// 当前登录孩子的本机用户编号；[load] 的 studentId 优先。
  final String? userId;
  final ProgressStorage? storage;

  /// 知识点编号 → 名称；默认读内容包。
  final Future<Map<String, String>> Function()? namesLoader;
  final DateTime Function() _today;

  @override
  SubjectCode get subject => SubjectCode.physics;

  @override
  Future<SubjectLearned> load({String? studentId}) async {
    final uid = (studentId ?? userId ?? '').trim();
    if (uid.isEmpty) {
      return SubjectLearned(subject: SubjectCode.physics, learnedCount: 0);
    }
    final names = await (namesLoader ?? _defaultNames)();
    final store = storage ?? ProgressStorageHolder.current;
    final growth =
        await PhysicsGrowthRepository(store, userId: UserId(uid)).load();
    final book = await ReviewBookRepository(store, userId: UserId(uid)).load();
    final due = book.planToday(_today()).knowledgePointIds.toSet();
    return buildPhysicsLearned(growth: growth, names: names, dueIds: due);
  }

  static Future<Map<String, String>> _defaultNames() async {
    final table = await KnowledgePointRepository(rootBundle).load();
    return {
      for (final p in table.points)
        if (p.name.trim().isNotEmpty) p.id: p.name,
    };
  }
}
