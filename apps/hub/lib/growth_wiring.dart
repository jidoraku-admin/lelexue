import 'package:lelexue_chemistry/content/chemistry_assets.dart'
    show chemistryBundle;
import 'package:lelexue_chemistry/content/chemistry_edition.dart'
    show ChemistryEdition, loadChemistryEditions;
import 'package:lelexue_chemistry/content/chemistry_catalog.dart'
    show loadChemistryCatalog;
import 'package:lelexue_chemistry/growth_export.dart' as chemistry;
import 'package:lelexue_chinese/domain/textbook_toc.dart' show loadTextbookToc;
import 'package:lelexue_chinese/growth_export.dart' as chinese;
import 'package:lelexue_english/data/unit_index.dart' show UnitIndex;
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
import 'package:shared/growth/lesson_index.dart';
import 'package:shared/progress/persistent_progress_storage.dart';

import 'growth_page.dart';

/// 一科导出给成长一页的三项（growth-page.md §2）：名称表、已上线总数、今日待复习数。
class SubjectGrowthData {
  const SubjectGrowthData({
    required this.names,
    required this.total,
    required this.dueCount,
    this.startedCount,
    this.unitTitles = const {},
    this.volumeLabel,
    this.lessons = const [],
    this.learnedLessons,
  });

  /// 本册课表（课的总数与课名，首页「已学 N / M 课」用；「课」按课表里的课，不是知识点）。
  final List<LessonRef> lessons;

  /// 本机已学完的课（键 `单元-课`，可选）；与按知识点推出的已学课取并集。
  final Future<Set<String>> Function(String userId)? learnedLessons;

  /// 本科自带的版本册次（无 editions.json 的科用）。
  final String? volumeLabel;

  /// 单元序号（从 1 起，与知识点编号里的 uNN 一致）→ 课本目录里的单元名；取不到为空。
  final Map<int, String> unitTitles;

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

/// 单元名只是展示用：读不到返回空表，不拖累该科其他导出。
Future<Map<int, String>> _guard(Future<Map<int, String>> Function() f) async {
  try {
    return await f();
  } catch (_) {
    return const {};
  }
}

Future<List<LessonRef>> _guardLessons(Future<List<LessonRef>> Function() f) async {
  try {
    return await f();
  } catch (_) {
    return const [];
  }
}

/// 五科导出的默认读取方式（S-61-a）。各科内容包由各科自己的加载函数读取，hub 不硬编码名称。
final Map<SubjectCode, SubjectGrowthLoader> defaultGrowthLoaders = {
  SubjectCode.english: () async => SubjectGrowthData(
        names: await english.englishKnowledgePointNames(),
        total: await english.englishKnowledgePointTotal(),
        dueCount: english.dueCount,
        startedCount: english.englishStartedCount,
        volumeLabel: await const UnitIndex().editionTitle(),
        lessons: await _guardLessons(english.englishLessonRefs),
        learnedLessons: english.englishLearnedLessonKeys,
        unitTitles: await _guard(() async {
          final units = await const UnitIndex().load();
          return {
            for (var i = 0; i < units.length; i++)
              i + 1: '${units[i].code} ${units[i].title}',
          };
        }),
      ),
  SubjectCode.math: () async {
    final c = await loadMathCatalog(loadMathAsset);
    return SubjectGrowthData(
      names: math.mathKnowledgePointNames(c),
      total: math.mathOnlineKnowledgePointCount(c),
      dueCount: math.dueCount,
      lessons: math.mathLessonRefs(c),
      learnedLessons: (userId) => math.mathLearnedLessonKeys(userId, catalog: c),
      unitTitles: {
        for (final u in c.units) u.unitNo: '第${u.unitNo}单元 ${u.title}',
      },
    );
  },
  SubjectCode.chinese: () async {
    final e = await chinese.loadChineseGrowthExport();
    return SubjectGrowthData(
      names: e.knowledgePointNames,
      total: e.publishedCount,
      dueCount: e.dueCount,
      lessons: e.lessons,
      // 统编版目录没有单元主题名，只用「第 N 单元」。
      unitTitles: await _guard(() async {
        final toc = await loadTextbookToc();
        return {for (final u in toc.units) u.no: '第${u.no}单元'};
      }),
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
      lessons: e.lessons,
      learnedLessons: e.learnedLessonKeys,
      unitTitles: {
        for (var i = 0; i < PhysicsCatalog.current.units.length; i++)
          i + 1: PhysicsCatalog.current.units[i].title,
      },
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
      lessons: chemistry.chemistryLessonRefs(catalog: c),
      learnedLessons: (userId) =>
          chemistry.chemistryLearnedLessonKeys(userId, catalog: c),
      unitTitles: Map.of(c.unitTitles),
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
      unitTitles: {
        for (final e in data.entries)
          if (e.value.unitTitles.isNotEmpty) e.key: e.value.unitTitles,
      },
      volumeLabels: {
        for (final e in data.entries)
          if ((e.value.volumeLabel ?? '').isNotEmpty) e.key: e.value.volumeLabel!,
      },
      lessons: LessonIndex({
        for (final e in data.entries)
          if (e.value.lessons.isNotEmpty) e.key: e.value.lessons,
      }),
      learnedLessons: {
        for (final e in data.entries)
          if (e.value.learnedLessons != null) e.key: e.value.learnedLessons!,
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
