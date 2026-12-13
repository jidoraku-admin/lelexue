import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

/// 已通过第 1–5 章 Boss 的存储：入口六章全部开放（测试直接进入后面章节的关卡用）。
ProgressStorage unlockedPhysicsStorage(UserId userId) {
  final s = InMemoryProgressStorage();
  ChapterProgressRepository(s, userId: userId)
      .save(const ChapterProgress(bosses: {1, 2, 3, 4, 5}));
  return s;
}
