// 第一章「机械运动」闯关顺序（设计稿 §7：P1 → P2 → P3 → P4，通关解锁徽章）。
//
// 决定（小事，物理对话 2026-12-02）：
// - 「通关」= 答完本关全部题目并在总结页点「完成本关」。错题不扣分，不影响通关（§2.3）。
// - 进度只保存在内存中；持久化依赖身份与存储（F10，等 #23），本轮不做。

/// 第一章的关卡编号，顺序即闯关顺序。
const List<String> chapterOneLevelOrder = ['p1', 'p2', 'p3', 'p4'];

/// 全部通关后获得的徽章名（§7）。
const String chapterOneBadgeName = '机械运动观测区';

class ChapterOneProgress {
  const ChapterOneProgress([this.passed = const <String>{}]);

  /// 已通关的关卡编号。
  final Set<String> passed;

  bool isPassed(String levelId) => passed.contains(levelId);

  /// 第一关始终可进入；其余关卡需要上一关通关。未知编号视为不可进入。
  bool isUnlocked(String levelId) {
    final i = chapterOneLevelOrder.indexOf(levelId);
    if (i < 0) return false;
    if (i == 0) return true;
    return passed.contains(chapterOneLevelOrder[i - 1]);
  }

  bool get allPassed => chapterOneLevelOrder.every(passed.contains);

  ChapterOneProgress withPassed(String levelId) =>
      ChapterOneProgress({...passed, levelId});
}
