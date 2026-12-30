import 'package:lelexue_chemistry/content/chemistry_assets.dart'
    show chemistryBundle;
import 'package:lelexue_chemistry/content/chemistry_edition.dart'
    show ChemistryEdition, loadChemistryEditions;
import 'package:lelexue_chemistry/content/chemistry_catalog.dart'
    show loadChemistryCatalog;
import 'package:lelexue_chemistry/content/chemistry_edition.dart'
    show ChemistryEdition, loadChemistryEditions;
import 'package:lelexue_chemistry/growth_export.dart' as chemistry;
import 'package:lelexue_chinese/growth_export.dart' as chinese;
import 'package:lelexue_english/growth_export.dart' as english;
import 'package:lelexue_math/catalog/math_catalog.dart' show loadMathCatalog;
import 'package:lelexue_math/growth_export.dart' as math;
import 'package:lelexue_math/unit01/unit01_loader.dart' show loadMathAsset;
import 'package:lelexue_physics/core/catalog.dart' show PhysicsCatalog;
import 'package:lelexue_physics/core/physics_assets.dart'
    show PhysicsAssetBundle;
import 'package:lelexue_physics/data/knowledge_points.dart'
    show KnowledgePointRepository;
import 'package:lelexue_physics/growth_export.dart' as physics;
import 'package:shared/core/subject_code.dart';
import 'package:shared/progress/persistent_progress_storage.dart';

import 'growth_page.dart';

/// 一科导出给成长一页的三项（growth-page.md §2）：名称表、已上线总数、今日待复习数。
class SubjectGrowthData {
  const SubjectGrowthData({
    required this.names,
    required this.total,
    required this.dueCount,
    this.startedCount,
  });

  final Map<String, String> names;
  final int total;
  final Future<int> Function(String userId) dueCount;

  /// 本机已开始学的知识点数（可选，S-81-m）；首页卡与服务端已学数取较大值。
  final Future<int> Function(String userId)? startedCount;
}

/// 注入 [GrowthPage] 的两样东西：名称表与总数，待复习数来源。
class GrowthWiring {
  const GrowthWiring({required this.catalog, required this.reviewDue});

  final GrowthCatalog catalog;
  final ReviewDueSource reviewDue;
}

typedef SubjectGrowthLoader = Future<SubjectGrowthData> Function();

/// 五科导出的默认读取方式（S-61-a）。各科内容包由各科自己的加载函数读取，hub 不硬编码名称。
final Map<SubjectCode, SubjectGrowthLoader> defaultGrowthLoaders = {
  SubjectCode.english: () async => SubjectGrowthData(
    names: await english.englishKnowledgePointNames(),
    total: await english.englishKnowledgePointTotal(),
    dueCount: english.dueCount,
    startedCount: english.englishStartedCount,
  ),
  SubjectCode.math: () async {
    final c = await loadMathCatalog(loadMathAsset);
    return SubjectGrowthData(
      names: math.mathKnowledgePointNames(c),
      total: math.mathOnlineKnowledgePointCount(c),
      dueCount: math.dueCount,
    );
  },
  SubjectCode.chinese: () async {
    final e = await chinese.loadChineseGrowthExport();
    return SubjectGrowthData(
      names: e.knowledgePointNames,
      total: e.publishedCount,
      dueCount: e.dueCount,
    );
  },
  SubjectCode.physics: () async {
    await PhysicsCatalog.ensureLoaded();
    final table = await KnowledgePointRepository(PhysicsAssetBundle()).load();
    final e = physics.PhysicsGrowthExport(
      table: table,
      storage: ProgressStorageHolder.current,
    );
    return SubjectGrowthData(
      names: e.names,
      total: e.totalKnowledgePoints,
      dueCount: e.dueCount,
    );
  },
  SubjectCode.chemistry: () async {
    // 化学资源路径带版本与册（#8749）：还没进过化学入口时当前册为空，先装入缺省册。
    if (ChemistryEdition.current.edition.isEmpty) {
      (await loadChemistryEditions(chemistryBundle)).install(null, null);
    }
    final c = await loadChemistryCatalog(chemistryBundle);
    return SubjectGrowthData(
      names: chemistry.chemistryKnowledgePointNames(catalog: c),
      total: chemistry.chemistryPublishedKnowledgePointCount(catalog: c),
      dueCount: (userId) => chemistry.dueCount(userId, catalog: c),
    );
  },
};

/// 逐科读取导出并组装注入物。某科读取失败或超时只让该科缺席
/// （无名称则不显示知识点，无待复习数则不显示提示），不影响其他科与成长页。
Future<GrowthWiring> loadGrowthWiring({
  Map<SubjectCode, SubjectGrowthLoader>? loaders,
  Duration timeout = const Duration(seconds: 5),
}) async {
  final src = loaders ?? defaultGrowthLoaders;
  final data = <SubjectCode, SubjectGrowthData>{};
  await Future.wait([
    for (final e in src.entries)
      () async {
        try {
          data[e.key] = await e.value().timeout(timeout);
        } catch (_) {
          // 该科缺席。
        }
      }(),
  ]);
  return GrowthWiring(
    catalog: GrowthCatalog(
      names: {
        for (final e in data.entries)
          if (e.value.names.isNotEmpty) e.key: e.value.names,
      },
      totalOnline: {
        for (final e in data.entries)
          if (e.value.total > 0) e.key: e.value.total,
      },
      localStarted: {
        for (final e in data.entries)
          if (e.value.startedCount != null) e.key: e.value.startedCount!,
      },
    ),
    reviewDue: SubjectsReviewDueSource({
      for (final e in data.entries) e.key: e.value.dueCount,
    }),
  );
}

/// 汇总各科今日待复习数。某科读取失败时该科不出现在结果里（页面不显示该科提示）。
class SubjectsReviewDueSource implements ReviewDueSource {
  const SubjectsReviewDueSource(this._readers);

  final Map<SubjectCode, Future<int> Function(String userId)> _readers;

  @override
  Future<Map<SubjectCode, int>> dueCounts(String userId) async {
    final out = <SubjectCode, int>{};
    await Future.wait([
      for (final e in _readers.entries)
        () async {
          try {
            final n = await e.value(userId);
            if (n >= 0) out[e.key] = n;
          } catch (_) {
            // 该科读不到就不提示。
          }
        }(),
    ]);
    return out;
  }
}
