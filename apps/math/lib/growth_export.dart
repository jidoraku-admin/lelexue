// 成长一页接入（MA-55，growth-page.md §2、S-51-b）：导出三项供 hub 注入。
// 全部来自本科内容包（MathCatalog）或本科自己的存储，不硬编码；hub 注入由 S-61-a 做。
import 'catalog/math_catalog.dart';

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

/// ③ 今日待复习数；读取失败按 0 处理（页面不显示待复习提示）。
Future<int> dueCount(String userId) async {
  try {
    final n = await _dueReader(userId);
    return n < 0 ? 0 : n;
  } catch (_) {
    return 0;
  }
}
