// 成长一页接入（MA-55，growth-page.md §2、S-51-b）：导出三项供 hub 注入。
// 全部来自本科内容包（MathCatalog）或本科自己的存储，不硬编码；hub 注入由 S-61-a 做。
import 'package:shared/core/user_id.dart';
import 'package:shared/growth/lesson_index.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'catalog/math_catalog.dart';
import 'learn/learn_state.dart';
import 'progress/math_progress.dart';
import 'unit01/unit01_loader.dart' show loadMathAsset;
import 'units/lesson_progress.dart' show lessonCompleted, summarizeItems;
import 'units/unit_manifest.dart' show mathUnitManifest;
import 'progress/progress_scope.dart';

/// ① 知识点名称表：完整知识点编号 → 名称。
/// 内容包的最小命名单位是课，课内知识点共用课名；课名为空的不导出。
Map<String, String> mathKnowledgePointNames([MathCatalog? catalog]) {
  final c = catalog ?? MathCatalogRegistry.current;
  final names = <String, String>{};
  for (final lesson in c.lessons) {
    final name = lesson.name.trim();
    if (name.isEmpty) continue;
    for (final id in lesson.kpIds) {
      names[id] = name;
    }
  }
  return Map.unmodifiable(names);
}

/// ② 已上线知识点总数：本册内容包清单中的知识点（去重）个数。
int mathOnlineKnowledgePointCount([MathCatalog? catalog]) {
  final c = catalog ?? MathCatalogRegistry.current;
  return {for (final l in c.lessons) ...l.kpIds}.length;
}

/// 读取本科复习调度记录（spaced-review.md §3）的函数；返回今日到期的知识点数。
typedef MathReviewDueReader = Future<int> Function(String userId);

/// 本科暂无本地调度记录（调度在数据平台，见 spaced_review.dart），默认读取器返回 0；
/// 本科有调度存储后，用 [installMathReviewDueReader] 安装读取器。
MathReviewDueReader _dueReader = (_) async => 0;

void installMathReviewDueReader(MathReviewDueReader reader) =>
    _dueReader = reader;

/// 仅供测试：恢复默认读取器。
void resetMathReviewDueReader() => _dueReader = (_) async => 0;

/// ④ 本机已开始学的知识点数（MA-191，同英语 S-81-m）：本机已发放 `知识点|级别` 的知识点去重数。
/// hub 数学卡只看服务端掌握记录时，做完练习仍显示「还没开始」；hub 用本数补上（取较大值）。
/// 只读，读不到按 0。
Future<int> mathStartedCount(
  String userId, {
  MathCatalog? catalog,
  ProgressStorage? storage,
  MathProgressScope scope = const MathProgressScope.legacy(),
}) async {
  try {
    final names = mathKnowledgePointNames(catalog);
    final progress = await MathProgressRepository(
      storage ?? ProgressStorageHolder.current,
      userId: UserId(userId),
      scope: scope,
    ).load();
    final started = <String>{};
    for (final key in progress.awarded) {
      final i = key.lastIndexOf('|');
      final id = i < 0 ? key : key.substring(0, i);
      if (names.containsKey(id)) started.add(id);
    }
    return started.length;
  } catch (_) {
    return 0;
  }
}

/// ③ 今日待复习数；读取失败按 0 处理（页面不显示待复习提示）。
Future<int> dueCount(String userId) async {
  try {
    final n = await _dueReader(userId);
    return n < 0 ? 0 : n;
  } catch (_) {
    return 0;
  }
}

/// ④ 本册课表（含综合与实践拓展课，共 40 课，与数学首页「已学 N / M 课」同口径）：
/// 单元序号、课序号、课名、挂的完整知识点编号。
List<LessonRef> mathLessonRefs([MathCatalog? catalog]) {
  final c = catalog ?? MathCatalogRegistry.current;
  return [
    for (final l in c.lessons)
      LessonRef(
        unitNo: l.unitNo,
        lessonNo: l.lessonNo,
        name: l.name,
        kpIds: (l.kpIds.toList()..sort()),
      ),
  ];
}

/// 各单元有基础练习题的知识点（星级以它为准）；某单元的数据读不到时该单元不在结果里。
Future<Map<int, Set<String>>> mathKpsWithItemsByUnit({
  Future<String> Function(String path)? readAsset,
}) async {
  final read = readAsset ?? loadMathAsset;
  final out = <int, Set<String>>{};
  for (final u in mathUnitManifest) {
    final f = u.dataFile;
    if (f == null) continue;
    try {
      out[u.unitNo] = summarizeItems(await read(f)).kps;
    } catch (_) {}
  }
  return out;
}

/// ⑤ 本机已「完成」的课（键 `单元-课`）：完成＝学完且练到 1★，「闯」不计（五科统一口径）。
/// 学完读本机学习状态，1★ 读本机经验记录里的「知识点|1」；与数学首页「已完成 N / M 课」同一份存储。
/// 某单元的题目数据读不到（不知道哪些知识点有题）时，该单元退回只看学完。
Future<Set<String>> mathLearnedLessonKeys(
  String userId, {
  MathCatalog? catalog,
  ProgressStorage? storage,
  Future<String> Function(String path)? readAsset,
}) async {
  if (userId.trim().isEmpty) return const {};
  final c = catalog ?? MathCatalogRegistry.current;
  final store = storage ?? ProgressStorageHolder.current;
  final scope = MathProgressScope(edition: c.edition, volume: c.volume);
  final ids = await LearnStateRepository(
    store,
    userId: UserId(userId),
    scope: scope,
  ).load();
  final awarded = (await MathProgressRepository(
    store,
    userId: UserId(userId),
    scope: scope,
  ).load())
      .awarded;
  final kps = await mathKpsWithItemsByUnit(readAsset: readAsset);
  final out = <String>{};
  for (final l in c.lessons) {
    final u = l.unitNo.toString().padLeft(2, '0');
    final n = l.lessonNo.toString().padLeft(2, '0');
    final learned = ids.contains('${l.kpPrefix}.u$u.l$n');
    final items = kps[l.unitNo];
    final done = items == null
        ? learned
        : lessonCompleted(l,
            learned: learned, awarded: awarded, kpsWithItems: items);
    if (done) out.add(LessonRef.lessonKey(l.unitNo, l.lessonNo));
  }
  return out;
}
