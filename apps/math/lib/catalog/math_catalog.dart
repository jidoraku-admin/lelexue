// 数学目录数据（MA-49-a，S-54-a 契约）：单元清单与课表来自 assets 下的
// editions.json 与 <版本>/<册>/catalog.json，代码不写死版本、册别、单元与课本内容。
// 换版本或换册只换数据；本文件只依赖 dart:convert，测试可直接用字符串解析。
import 'dart:convert';

import 'package:shared/story_film/story_film.dart' show StoryFilm;

import '../dragbuild/drag_build_math.dart';
import '../dragbuild/drag_build_puzzles.dart';
import '../units/lesson_manifest.dart';
import '../units/unit_concepts.dart';
import '../units/unit_manifest.dart';

/// 一册的目录：单元清单 + 课表。
class MathCatalog {
  const MathCatalog({
    required this.edition,
    required this.volume,
    required this.kpPrefix,
    required this.units,
    required this.lessons,
    required this.lessonOpenings,
    this.lessonGoals = const {},
    this.concepts = const [],
    this.buildPuzzles = const [],
    this.conceptsFile,
    this.buildPuzzlesFile,
    this.subjectArt,
  });

  /// 版本码、册码，与目录所在路径一致（契约 1.1）。
  final String edition;
  final String volume;

  /// 知识点完整编号的前缀（如 `math.g3.v1`），完整编号为 `<前缀>.uNN.kNNN`。
  final String kpPrefix;

  final List<UnitSpec> units;

  /// 本册资源根目录（相对包根，MA-49-d）：`assets/<版本>/<册>`。
  String get assetBase => 'assets/$edition/$volume';

  /// 本册第 [unitNo] 单元的学习数据路径：`<assetBase>/learn/unitNN.json`。
  String learnAssetPath(int unitNo) =>
      '$assetBase/learn/unit${unitNo.toString().padLeft(2, '0')}.json';

  /// 全部课，按单元、课序排列。
  final List<LessonSpec> lessons;

  /// `'<单元号>-<课号>'` → 本课向导开场白。
  final Map<String, String> lessonOpenings;

  /// `'<单元号>-<课号>'` → 本课学习目标「学完你能……」（MA-51）；缺省的课不显示。
  final Map<String, String> lessonGoals;

  /// 概念动画清单（concepts.json，MA-49-c）；目录未声明时为空。
  final List<UnitConcept> concepts;

  /// 方块搭建题（build_puzzles.json，MA-49-c）；目录未声明时为空。
  final List<BuildPuzzle> buildPuzzles;

  /// 目录里声明的附属数据文件名（相对 catalog.json 所在目录），没有则 null。
  final String? conceptsFile;
  final String? buildPuzzlesFile;

  /// 本册学科主插画（缺单元图时的兜底，MA-50-a）；目录未声明时为 null。
  final String? subjectArt;

  /// 换上概念动画与搭建题（加载器读完附属文件后调用）。
  MathCatalog withData({
    List<UnitConcept>? concepts,
    List<BuildPuzzle>? buildPuzzles,
  }) => MathCatalog(
    edition: edition,
    volume: volume,
    kpPrefix: kpPrefix,
    units: units,
    lessons: lessons,
    lessonOpenings: lessonOpenings,
    lessonGoals: lessonGoals,
    concepts: concepts ?? this.concepts,
    buildPuzzles: buildPuzzles ?? this.buildPuzzles,
    conceptsFile: conceptsFile,
    buildPuzzlesFile: buildPuzzlesFile,
    subjectArt: subjectArt,
  );

  /// 解析 catalog.json 文本；格式不对时抛 [FormatException]。
  factory MathCatalog.parse(String json) {
    final root = jsonDecode(json);
    if (root is! Map<String, dynamic>) {
      throw const FormatException('catalog 根节点必须是对象');
    }
    final edition = _str(root, 'edition');
    final volume = _str(root, 'volume');
    final kpPrefix = _str(root, 'kpPrefix');
    final rawUnits = root['units'];
    if (rawUnits is! List || rawUnits.isEmpty) {
      throw const FormatException('catalog 缺少 units');
    }
    final units = <UnitSpec>[];
    final lessons = <LessonSpec>[];
    final openings = <String, String>{};
    final goals = <String, String>{};
    final seenUnits = <int>{};
    for (final u in rawUnits) {
      if (u is! Map<String, dynamic>) {
        throw const FormatException('unit 必须是对象');
      }
      final no = _int(u, 'no');
      if (!seenUnits.add(no)) throw FormatException('单元号重复：$no');
      final tool = u['tool'];
      units.add(
        UnitSpec(
          unitNo: no,
          title: _str(u, 'title'),
          dataFile: u['dataFile'] as String?,
          applyDataFile: u['applyDataFile'] as String?,
          allowedGames: {for (final g in _list(u, 'allowedGames')) g as String},
          guideOpening: _str(u, 'guideOpening'),
          entryText: _str(u, 'entryText'),
          unlockLevel: _int(u, 'unlockLevel'),
          correctText: u['correctText'] as String? ?? '对啦！',
          conceptKey: u['conceptKey'] as String?,
          conceptKeys: [
            for (final k in (u['conceptKeys'] as List? ?? const []))
              k as String,
          ],
          stepFiles: {
            for (final e
                in (u['stepFiles'] as Map<String, dynamic>? ?? const {})
                    .entries)
              e.key: e.value as String,
          },
          learnFile: u['learnFile'] as String?,
          intro: u['intro'] as String?,
          hasChallenge: u['challenge'] == true,
          finishText: u['finishText'] as String?,
          viewpointConcepts: u['viewpointConcepts'] == true,
          thumbFile: u['thumb'] as String?,
          storyFilm: StoryFilm.tryFromJson(u['storyFilm']),
          tool: tool is Map<String, dynamic>
              ? ToolSpec(id: _str(tool, 'id'), name: _str(tool, 'name'))
              : null,
        ),
      );
      final seenLessons = <int>{};
      for (final l in _list(u, 'lessons')) {
        final lm = l as Map<String, dynamic>;
        final lessonNo = _int(lm, 'no');
        if (!seenLessons.add(lessonNo)) {
          throw FormatException('单元 $no 的课号重复：$lessonNo');
        }
        lessons.add(
          LessonSpec(
            unitNo: no,
            lessonNo: lessonNo,
            name: _str(lm, 'title'),
            kps: [for (final k in _list(lm, 'kps')) k as String],
            extension: lm['extension'] == true,
            mainGame: lm['mainGame'] is String
                ? lm['mainGame'] as String
                : null,
            checkItemIds: [
              if (lm['checkItemIds'] is List)
                for (final c in lm['checkItemIds'] as List) c as String,
            ],
            groupSize: lm['groupSize'] is int
                ? (lm['groupSize'] as int).clamp(1, 5)
                : 5,
            kpPrefix: kpPrefix,
          ),
        );
        final opening = lm['opening'];
        if (opening is String) openings['$no-$lessonNo'] = opening;
        final goal = lm['goal'];
        if (goal is String && goal.isNotEmpty) goals['$no-$lessonNo'] = goal;
      }
    }
    return MathCatalog(
      edition: edition,
      volume: volume,
      kpPrefix: kpPrefix,
      units: List.unmodifiable(units),
      lessons: List.unmodifiable(lessons),
      lessonOpenings: Map.unmodifiable(openings),
      lessonGoals: Map.unmodifiable(goals),
      conceptsFile: root['conceptsFile'] as String?,
      buildPuzzlesFile: root['buildPuzzlesFile'] as String?,
      subjectArt: root['subjectArt'] as String?,
    );
  }

  static String _str(Map<String, dynamic> m, String k) {
    final v = m[k];
    if (v is! String || v.isEmpty) throw FormatException('缺少字符串字段 $k');
    return v;
  }

  static int _int(Map<String, dynamic> m, String k) {
    final v = m[k];
    if (v is! int) throw FormatException('缺少整数字段 $k');
    return v;
  }

  static List<dynamic> _list(Map<String, dynamic> m, String k) {
    final v = m[k];
    if (v is! List) throw FormatException('缺少列表字段 $k');
    return v;
  }
}

/// 读取资源文本的函数（相对 assets 根的路径，如 `assets/editions.json`）。
typedef MathAssetReader = Future<String> Function(String path);

/// 从 editions.json 找到默认册的 catalog 路径（相对 assets/，契约 1.3）。
/// [edition]、[volume] 缺省取默认；指定的册不存在或未 published 时回落到默认册。
String catalogPathFromEditions(
  String editionsJson, {
  String? edition,
  String? volume,
}) {
  final root = jsonDecode(editionsJson) as Map<String, dynamic>;
  String? find(String? e, String? v) {
    for (final ed in root['editions'] as List) {
      if (ed['code'] != e) continue;
      for (final g in ed['grades'] as List) {
        for (final vol in g['volumes'] as List) {
          if (vol['code'] == v && vol['status'] == 'published') {
            return vol['catalog'] as String;
          }
        }
      }
    }
    return null;
  }

  final path =
      find(edition, volume) ??
      find(root['defaultEdition'] as String, root['defaultVolume'] as String);
  if (path == null) {
    throw const FormatException('editions.json 的默认册不是 published');
  }
  return path;
}

/// 当前生效的目录。入口启动时安装，之后同步读取。
class MathCatalogRegistry {
  MathCatalogRegistry._();

  static MathCatalog? _current;

  static bool get isInstalled => _current != null;

  static MathCatalog get current {
    final c = _current;
    if (c == null) {
      throw StateError('数学目录尚未加载：入口须先 await loadMathCatalog()');
    }
    return c;
  }

  static void install(MathCatalog catalog) => _current = catalog;

  /// 仅供测试：清除已安装的目录。
  static void reset() => _current = null;
}

/// 读取 editions.json 与目标册 catalog.json 并安装为当前目录；已安装时直接返回。
Future<MathCatalog> loadMathCatalog(
  MathAssetReader read, {
  String? edition,
  String? volume,
  bool force = false,
}) async {
  if (!force && MathCatalogRegistry.isInstalled) {
    return MathCatalogRegistry.current;
  }
  final editions = await read('assets/editions.json');
  final rel = catalogPathFromEditions(
    editions,
    edition: edition,
    volume: volume,
  );
  var catalog = MathCatalog.parse(await read('assets/$rel'));
  // 附属数据文件与 catalog.json 同目录（MA-49-c）。
  final dir = rel.substring(0, rel.lastIndexOf('/') + 1);
  final cf = catalog.conceptsFile;
  final pf = catalog.buildPuzzlesFile;
  catalog = catalog.withData(
    concepts: cf == null
        ? null
        : parseUnitConcepts(await read('assets/$dir$cf')),
    buildPuzzles: pf == null
        ? null
        : parseBuildPuzzles(await read('assets/$dir$pf'), catalog.kpPrefix),
  );
  MathCatalogRegistry.install(catalog);
  return catalog;
}
