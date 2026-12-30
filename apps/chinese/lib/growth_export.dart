/// 成长一页接入（CH-80，docs/architecture/shared/growth-page.md §2、S-51-b）：
/// 导出知识点名称表、已上线知识点总数、今日待复习数，供 hub 注入（hub 注入由 S-61-a 做）。
///
/// 名称与总数全部来自本科内容包（知识点映射 + 课本目录），不硬编码；
/// 查不到名称的知识点不导出（不显示编码）。待复习数只读本科自己的复习调度记录。
library;

import 'package:shared/core/user_id.dart';
import 'package:shared/growth/lesson_index.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'data/asset_paths.dart' show defaultChineseEdition, defaultChineseVolume;
import 'domain/knowledge_map.dart';
import 'domain/review_book.dart';
import 'domain/textbook_toc.dart';
import 'entry.dart' show loadChineseKnowledgeMap;

final RegExp _kpId = RegExp(r'^chinese\.g\d+\.v\d+\.u(\d+)\.k(\d+)$');

/// k900 起是「单元·步骤」兜底编号，不算已上线知识点。
bool _isPublished(String id) {
  final m = _kpId.firstMatch(id);
  return m != null && int.parse(m.group(2)!) < 900;
}

/// 由内容包生成名称表：k101～k149 取第 1～49 课课题，k150、k200 取单元内固定叫法；其余不导出。
Map<String, String> chineseKnowledgePointNames(
  ChineseKnowledgeMap map,
  TextbookToc toc,
) {
  final titles = {
    for (final u in toc.units)
      for (final l in u.lessons) l.no: l.title,
  };
  final out = <String, String>{};
  for (final id in map.allKnowledgePoints) {
    final m = _kpId.firstMatch(id);
    if (m == null) continue;
    final unit = int.parse(m.group(1)!);
    final k = int.parse(m.group(2)!);
    String? name;
    if (k >= 101 && k <= 149) {
      final t = titles[k - 100];
      if (t != null) name = '$t（识字）';
    } else if (k == 150) {
      name = '第 $unit 单元 词语接龙';
    } else if (k == 200) {
      name = '第 $unit 单元 词句与阅读运用';
    }
    if (name != null) out[id] = name;
  }
  return out;
}

/// 本科导出给成长一页的三项。
class ChineseGrowthExport {
  const ChineseGrowthExport({
    required this.knowledgePointNames,
    required this.publishedCount,
    required this.dueCount,
    this.lessons = const [],
  });

  /// 本册课表（课本目录里的课，课序号为全册连续编号）；每课挂「课次 + 100」号知识点（识字）。
  final List<LessonRef> lessons;

  /// 知识点名称表：knowledgePointId → 名称。
  final Map<String, String> knowledgePointNames;

  /// 已上线知识点总数（内容包清单）。
  final int publishedCount;

  /// 今日待复习数；本科暂无调度记录时返回 0。
  final Future<int> Function(String userId) dueCount;
}

/// 读取内容包，组装导出项。[storage] 缺省用 [ProgressStorageHolder.current]；[today] 便于测试。
Future<ChineseGrowthExport> loadChineseGrowthExport({
  ProgressStorage? storage,
  String? edition,
  String? volume,
  DateTime Function()? today,
  Future<ChineseKnowledgeMap> Function()? mapLoader,
  Future<TextbookToc> Function()? tocLoader,
}) async {
  final map =
      await (mapLoader ??
          () => loadChineseKnowledgeMap(
            edition: edition ?? defaultChineseEdition,
            volume: volume ?? defaultChineseVolume,
          ))();
  final toc =
      await (tocLoader ??
          () => loadTextbookToc(edition: edition, volume: volume))();
  final store = storage ?? ProgressStorageHolder.current;
  final names = chineseKnowledgePointNames(map, toc);
  return ChineseGrowthExport(
    lessons: chineseLessonRefs(toc, names.keys),
    knowledgePointNames: Map.unmodifiable(chineseKnowledgePointNames(map, toc)),
    publishedCount: map.allKnowledgePoints.where(_isPublished).length,
    dueCount: (userId) async {
      if (userId.trim().isEmpty) return 0;
      final book = await ChineseReviewBookRepository(
        store,
        userId: UserId(userId),
      ).load();
      return book.planToday((today ?? DateTime.now)()).knowledgePointIds.length;
    },
  );
}

/// 课表：课本目录里的每一课，挂该课的识字知识点（`...uNN.k(100+课次)`，名称表里有才挂）。
List<LessonRef> chineseLessonRefs(TextbookToc toc, Iterable<String> kpIds) {
  final ids = kpIds.toSet();
  String? find(int unit, int lessonNo) {
    for (final id in ids) {
      final m = _kpId.firstMatch(id);
      if (m != null &&
          int.parse(m.group(1)!) == unit &&
          int.parse(m.group(2)!) == 100 + lessonNo) {
        return id;
      }
    }
    return null;
  }

  return [
    for (final u in toc.units)
      for (final l in u.lessons)
        LessonRef(
          unitNo: u.no,
          lessonNo: l.no,
          name: l.title,
          kpIds: [?find(u.no, l.no)],
        ),
  ];
}
