import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../slices/unit_animation/unit_animation.dart';
import 'chemistry_edition.dart';
import '../scoring/chemistry_scoring.dart';
import 'lessons.dart';
import 'unit_manifest.dart';

/// 课表与进度页目录数据（C-IN-19，S-54-a 契约）。
///
/// 课表、知识点名、id 前缀、2★ 入口、各单元玩法文件全部来自
/// `assets/<版本>/<册>/data/chemistry_catalog.json`，代码不写死版本、册别、单元与课本内容。
/// 换版本或换册时只换数据文件。
String get chemistryCatalogAssetPath =>
    chemistryAssetPath('data/chemistry_catalog.json');

/// 进度页展示的一个知识点（短 id，如 u01.k001）。
class CatalogKnowledgePoint {
  const CatalogKnowledgePoint({required this.id, required this.title});
  final String id;
  final String title;
}

/// 某单元的 2★ 应用入口（每个知识点一页）。
class CatalogLevel2Entry {
  const CatalogLevel2Entry({
    required this.unit,
    required this.title,
    required this.point,
    required this.safetyNotice,
  });
  final int unit;
  final String title;

  /// 短 id，如 u02.k001。
  final String point;
  final String safetyNotice;
}

/// 某单元的实验与玩法数据文件（资源路径；没有的项为 null）。
/// 目录里的文件项可写成一个路径，也可写成路径数组（一个单元可有多个数据文件）。
List<String> _stringList(Object? v) => switch (v) {
  null => const [],
  String s => [s],
  List l => [for (final x in l) x as String],
  _ => throw FormatException('playFiles 的文件项必须是路径或路径数组：$v'),
};

class CatalogPlayFiles {
  const CatalogPlayFiles({
    this.experiments,
    this.builds = const [],
    this.sorts = const [],
  });
  final String? experiments;
  final List<String> builds;
  final List<String> sorts;
}

class ChemistryCatalog {
  const ChemistryCatalog({
    this.idPrefix = '',
    this.dropPoint = '',
    this.lessons = const [],
    this.knowledgePoints = const [],
    this.level2Entries = const [],
    this.playFiles = const {},
    this.unitTitles = const {},
    this.animations = const {},
  });

  /// 知识点 id 前缀（含结尾的点），如 chemistry.g9.v1.。
  final String idPrefix;

  /// 第一单元下落选择所用知识点（短 id）。
  final String dropPoint;
  final List<ChemistryLesson> lessons;
  final List<CatalogKnowledgePoint> knowledgePoints;
  final List<CatalogLevel2Entry> level2Entries;
  final Map<int, CatalogPlayFiles> playFiles;

  /// 单元号 → 单元标题，来自单元清单（chemistry_units.json）。
  final Map<int, String> unitTitles;

  /// 单元号 → 单元动画脚本（C-IN-21，来自 animations 清单列出的数据文件）。
  final Map<int, UnitAnimationSpec> animations;

  /// 按动画键（如 u2_01）取脚本；没有时返回 null。
  UnitAnimationSpec? animationByKey(String? key) {
    for (final a in animations.values) {
      if (a.animKey == key) return a;
    }
    return null;
  }

  /// 短 id → 完整 id。
  String fullId(String shortId) => '$idPrefix$shortId';

  /// 完整 id → 短 id（不带前缀时原样返回）。
  String shortId(String fullId) =>
      fullId.startsWith(idPrefix) ? fullId.substring(idPrefix.length) : fullId;

  /// 短 id 所属单元号，如 u02.k001 → 2。
  static int unitOf(String shortId) => int.parse(shortId.substring(1, 3));
}

/// 当前生效的目录。入口启动时由 [loadChemistryCatalog] 装入；
/// 测试可用 [installChemistryCatalog] 装入。
ChemistryCatalog chemistryCatalog = const ChemistryCatalog();

void installChemistryCatalog(ChemistryCatalog catalog) {
  chemistryCatalog = catalog;
}

/// 解析目录；[unitTitles] 来自单元清单。格式不合法时抛出 FormatException。
ChemistryCatalog parseChemistryCatalog(
  String raw, {
  Map<int, String> unitTitles = const {},
  Map<String, String> animationSources = const {},
}) {
  final root = jsonDecode(raw);
  if (root is! Map<String, dynamic>) {
    throw const FormatException('目录根节点必须是对象');
  }
  final prefix = root['idPrefix'];
  final drop = root['dropPoint'];
  final lessonsRaw = root['lessons'];
  final kpsRaw = root['knowledgePoints'] ?? const [];
  final l2Raw = root['level2Entries'] ?? const [];
  final playRaw = root['playFiles'] ?? const {};
  final animRaw = root['animations'] ?? const {};
  if (prefix is! String ||
      drop is! String ||
      lessonsRaw is! List ||
      kpsRaw is! List ||
      l2Raw is! List ||
      playRaw is! Map ||
      animRaw is! Map) {
    throw const FormatException('目录字段类型不正确');
  }
  final lessonIds = <String>{};
  final lessons = <ChemistryLesson>[];
  for (final l in lessonsRaw) {
    if (l is! Map<String, dynamic>) {
      throw const FormatException('lessons 的元素必须是对象');
    }
    final id = l['id'];
    final title = l['title'];
    final kind = l['kind'];
    final points = l['points'] ?? const [];
    final plays = l['plays'] ?? const [];
    if (id is! String ||
        title is! String ||
        kind is! String ||
        points is! List ||
        plays is! List) {
      throw const FormatException('课字段类型不正确');
    }
    if (!RegExp(r'^u\d{2}\.[a-z]\d+$').hasMatch(id)) {
      throw FormatException('课 id 格式不对：$id');
    }
    if (!lessonIds.add(id)) throw FormatException('课 id 重复：$id');
    final k = LessonKind.values.where((e) => e.name == kind);
    if (k.isEmpty) throw FormatException('课类型未知：$kind');
    final coversRaw = l['coversLevels'] ?? const <String, dynamic>{};
    if (coversRaw is! Map<String, dynamic>) {
      throw FormatException('课 $id 的 coversLevels 必须是对象');
    }
    final covers = <String, List<int>>{
      for (final e in coversRaw.entries) e.key: (e.value as List).cast<int>(),
    };
    final practiceRaw = l['practiceIds'] ?? const <dynamic>[];
    if (practiceRaw is! List) {
      throw FormatException('课 $id 的 practiceIds 必须是数组');
    }
    final entriesRaw = l['entries'] ?? const [];
    if (entriesRaw is! List) throw const FormatException('entries 必须是数组');
    final entries = <LessonEntryDef>[];
    for (final e in entriesRaw) {
      if (e is! Map<String, dynamic> ||
          e['kind'] is! String ||
          e['label'] is! String) {
        throw FormatException('课 $id 的 entries 元素不合法');
      }
      entries.add(
        LessonEntryDef(
          kind: e['kind'] as String,
          label: e['label'] as String,
          introTitle: (e['introTitle'] as String?) ?? '',
          title: (e['title'] as String?) ?? '',
          page: (e['page'] as String?) ?? '',
        ),
      );
    }
    lessons.add(
      ChemistryLesson(
        id,
        title,
        k.first,
        points: points.cast<String>(),
        plays: plays.cast<String>(),
        entries: entries,
        coversLevels: covers,
        practiceIds: practiceRaw.cast<String>(),
      ),
    );
  }
  final kps = <CatalogKnowledgePoint>[];
  for (final k in kpsRaw) {
    if (k is! Map<String, dynamic> ||
        k['id'] is! String ||
        k['title'] is! String) {
      throw const FormatException('knowledgePoints 的元素不合法');
    }
    kps.add(
      CatalogKnowledgePoint(id: k['id'] as String, title: k['title'] as String),
    );
  }
  final l2 = <CatalogLevel2Entry>[];
  for (final e in l2Raw) {
    if (e is! Map<String, dynamic> ||
        e['unit'] is! int ||
        e['title'] is! String ||
        e['point'] is! String ||
        e['safetyNotice'] is! String) {
      throw const FormatException('level2Entries 的元素不合法');
    }
    l2.add(
      CatalogLevel2Entry(
        unit: e['unit'] as int,
        title: e['title'] as String,
        point: e['point'] as String,
        safetyNotice: e['safetyNotice'] as String,
      ),
    );
  }
  final play = <int, CatalogPlayFiles>{};
  for (final e in playRaw.entries) {
    final unit = int.tryParse('${e.key}');
    final v = e.value;
    if (unit == null || v is! Map) {
      throw FormatException('playFiles 的键必须是单元号：${e.key}');
    }
    play[unit] = CatalogPlayFiles(
      experiments: (v['experiments'] as String?) == null
          ? null
          : chemistryResolvePath(v['experiments'] as String),
      builds: [
        for (final b in _stringList(v['builds'])) chemistryResolvePath(b),
      ],
      sorts: [for (final b in _stringList(v['sorts'])) chemistryResolvePath(b)],
    );
  }
  final anims = <int, UnitAnimationSpec>{};
  for (final e in animRaw.entries) {
    final unit = int.tryParse('${e.key}');
    final path = e.value;
    if (unit == null || path is! String) {
      throw FormatException('animations 的键必须是单元号、值必须是路径：${e.key}');
    }
    final raw = animationSources[path];
    if (raw == null) throw FormatException('动画脚本未提供：$path');
    anims[unit] = parseUnitAnimationSpec(raw);
  }
  return ChemistryCatalog(
    idPrefix: prefix,
    dropPoint: drop,
    lessons: lessons,
    knowledgePoints: kps,
    level2Entries: l2,
    playFiles: play,
    unitTitles: unitTitles,
    animations: anims,
  );
}

/// 从资源包加载目录与单元清单，并装入 [chemistryCatalog]。
Future<ChemistryCatalog> loadChemistryCatalog(AssetBundle bundle) async {
  await ensureChemistryEdition(bundle);
  final manifest = await loadUnitManifest(bundle);
  final raw = await bundle.loadString(chemistryCatalogAssetPath);
  final sources = <String, String>{};
  final listed = jsonDecode(raw);
  if (listed is Map<String, dynamic> && listed['animations'] is Map) {
    for (final p in (listed['animations'] as Map).values) {
      if (p is String) {
        sources[p] = await bundle.loadString(chemistryResolvePath(p));
      }
    }
  }
  final catalog = parseChemistryCatalog(
    raw,
    unitTitles: {for (final u in manifest) u.unit: u.title},
    animationSources: sources,
  );
  installChemistryCatalog(catalog);
  return catalog;
}

/// 读取旧粗编码→细分编码对照（C-IN-316）并装入计分；缺失或损坏时不继承（只是旧进度不迁移，不影响新作答）。
Future<void> loadLegacyKpSplit(AssetBundle bundle) async {
  // 旧粗编码只存在于缺省册；其他册没有旧进度，不读。
  if (!ChemistryEdition.current.isDefault) {
    ChemistryScoring.legacySplit = const {};
    ChemistryScoring.legacyLessons = const {};
    return;
  }
  try {
    final m = jsonDecode(
      await bundle.loadString(chemistryAssetPath('data/kp-legacy-split.json')),
    ) as Map<String, dynamic>;
    ChemistryScoring.legacyLessons = {
      for (final e in ((m['lessons'] ?? const {}) as Map<String, dynamic>).entries)
        e.key: (
          [for (final c in (e.value as Map)['old'] as List) c as String],
          [for (final c in (e.value as Map)['new'] as List) c as String],
        ),
    };
    ChemistryScoring.legacySplit = {
      for (final e in (m['split'] as Map<String, dynamic>).entries)
        e.key: [for (final c in e.value as List) c as String],
    };
  } catch (_) {
    ChemistryScoring.legacySplit = const {};
    ChemistryScoring.legacyLessons = const {};
  }
}
