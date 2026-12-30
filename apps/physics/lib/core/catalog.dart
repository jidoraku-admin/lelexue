// 物理教材目录（PH-IN-21，S-54-a 契约）：单元、课、关卡归属、入口步骤、章 Boss 与解锁条件都来自 catalog.json，
// 代码不写死版本、册别、单元名与课名。换册只换数据与目录文件。
import 'dart:convert';

import 'package:shared/story_film/story_film.dart';

import 'editions.dart';
import 'physics_assets.dart';

/// 一课。
class CatalogLesson {
  const CatalogLesson(this.title);
  final String title;
}

/// 单元内的一个数据关卡登记（关卡数据文件由 levels.json 给出）。
class CatalogLevel {
  const CatalogLevel(
    this.id,
    this.lesson,
    this.extraLessons, [
    this.lessonGroups = const {},
  ]);
  final String id;
  final int lesson;
  final List<int> extraLessons;

  /// 某课的题分成几组各出一关（课号 → 组名，如 1 → [a, b]；PH-IN-195）；没写的课只有一组。
  final Map<int, List<String>> lessonGroups;
}

/// 单元内的入口步骤。[type]：slice（P1–P4 闯关）、page（页面注册表里的页面）、levels（本单元的数据关卡）。
class CatalogStep {
  const CatalogStep({
    required this.type,
    this.lesson = 0,
    this.page,
    this.label,
    this.key,
    this.level,
  });
  final String type;
  final int lesson;
  final String? page;
  final String? label;
  final String? key;
  final String? level;
}

class CatalogUnit {
  const CatalogUnit({
    required this.code,
    required this.title,
    this.chapterLabel = '',
    this.badge = '',
    required this.unlockAfter,
    required this.lessons,
    required this.levels,
    required this.steps,
    required this.reviewTitle,
    required this.bossPage,
    required this.bossTitle,
    this.reviewAsset = '',
    this.bossAsset = '',
    this.thumb = '',
    this.storyFilm,
  });
  final String code;
  final String title;

  /// 入口名前缀（如「第一章」），关卡登记表的入口名只写关卡名（G3）。
  final String chapterLabel;

  /// 本单元闯关通关徽章名；空表示无徽章。
  final String badge;

  /// 需先通过 Boss 的单元编码；空表示始终开放。
  final List<String> unlockAfter;
  final List<CatalogLesson> lessons;
  final List<CatalogLevel> levels;
  final List<CatalogStep> steps;
  final String reviewTitle;
  final String bossPage;
  final String bossTitle;

  /// 本章复习题库文件名（相对本册 `data/`）；空时按 `<单元键>-review.json` 取。
  final String reviewAsset;

  /// 归类 Boss 数据文件名（相对本册 `data/`）；空表示该章 Boss 由 [bossPage] 码指定的专写页面承担。
  final String bossAsset;

  /// 单元缩略图（相对本册资源根目录，如 `art/ch01.svg`）；空表示未登记，显示学科主插画。
  final String thumb;

  /// 单元故事片（PH-IN-31，S-59-f）；目录没有这一项或字段不全时为 null，章页不显示卡片。
  final StoryFilm? storyFilm;
}

class PhysicsCatalog {
  PhysicsCatalog._(
    this.edition,
    this.volume,
    this.root,
    this.levelsIndex,
    this.units, {
    this.legacyProgress = true,
  });

  final String edition;
  final String volume;

  /// 本册资源根目录（以 / 结尾），如 `assets/<版本>/<册>/`；题库、学习数据路径由它拼出。
  final String root;
  final String levelsIndex;
  final List<CatalogUnit> units;

  /// 本册是否继承旧版（无版本、册）进度键：只有默认册继承，其他册从空进度开始（PH-IN-25）。
  final bool legacyProgress;

  /// 进度与掌握记录的版本册后缀，如 `pep.g8a`（用于存储 scope，见 [progressScope]）。
  String get scopeSuffix => '$edition.$volume';

  static PhysicsCatalog? _current;

  /// 已加载的目录；未加载时抛错（入口先 [ensureLoaded]）。
  static PhysicsCatalog get current =>
      _current ?? (throw StateError('PhysicsCatalog 尚未加载'));

  static bool get isLoaded => _current != null;

  /// 测试或入口注入。
  static set current(PhysicsCatalog c) => _current = c;

  /// 仅供测试：清空已加载目录。
  static void resetForTest() => _current = null;

  /// 加载目录；[edition]/[volume] 经 editions.json 解析目录文件，缺省或不可用时回落默认册。
  static Future<PhysicsCatalog> ensureLoaded({
    String? edition,
    String? volume,
    Future<String> Function(String asset) read = loadPhysicsString,
  }) async {
    if (_current != null) return _current!;
    final editions = PhysicsEditions.parse(
      await read(PhysicsEditions.editionsAsset),
    );
    final source = await read(editions.catalogAsset(edition, volume));
    final probe = parse(source);
    return _current ??= parse(
      source,
      legacyProgress:
          probe.edition == editions.defaultEdition &&
          probe.volume == editions.defaultVolume,
    );
  }

  static PhysicsCatalog parse(String source, {bool legacyProgress = true}) {
    final m = jsonDecode(source) as Map<String, dynamic>;
    final units = <CatalogUnit>[
      for (final u in (m['units'] as List).cast<Map<String, dynamic>>())
        CatalogUnit(
          // 契约单元码是 u01 形式（`code`）；运行时的进度键、课键沿用 `key`（如 ch01），旧数据没有 key 时用 code。
          code: (u['key'] as String?) ?? u['code'] as String,
          title: u['title'] as String,
          chapterLabel: (u['chapterLabel'] as String?) ?? '',
          badge: (u['badge'] as String?) ?? '',
          unlockAfter: ((u['unlockAfter'] as List?) ?? const []).cast<String>(),
          lessons: [
            for (final l in (u['lessons'] as List).cast<Map<String, dynamic>>())
              CatalogLesson(l['title'] as String),
          ],
          levels: [
            for (final l
                in ((u['levels'] as List?) ?? const [])
                    .cast<Map<String, dynamic>>())
              CatalogLevel(
                l['id'] as String,
                (l['lesson'] as int?) ?? 1,
                ((l['extraLessons'] as List?) ?? const []).cast<int>(),
                {
                  for (final e
                      in ((l['lessonGroups'] as Map?) ?? const {}).entries)
                    int.parse('${e.key}'): (e.value as List).cast<String>(),
                },
              ),
          ],
          steps: [
            for (final s
                in ((u['steps'] as List?) ?? const [])
                    .cast<Map<String, dynamic>>())
              CatalogStep(
                type: s['type'] as String,
                lesson: (s['lesson'] as int?) ?? 0,
                page: s['page'] as String?,
                label: s['label'] as String?,
                key: s['key'] as String?,
                level: s['level'] as String?,
              ),
          ],
          reviewTitle: (u['review'] as Map)['title'] as String,
          bossPage: (u['boss'] as Map)['page'] as String,
          bossTitle: (u['boss'] as Map)['title'] as String,
          reviewAsset: ((u['review'] as Map)['asset'] as String?) ?? '',
          bossAsset: ((u['boss'] as Map)['asset'] as String?) ?? '',
          thumb: (u['thumb'] as String?) ?? '',
          storyFilm: StoryFilm.tryFromJson(u['storyFilm']),
        ),
    ];
    return PhysicsCatalog._(
      m['edition'] as String,
      m['volume'] as String,
      m['root'] as String,
      m['levelsIndex'] as String,
      units,
      legacyProgress: legacyProgress,
    );
  }

  /// 学科主插画（缺图回退，S-58-d 出正式版前的兜底）。
  static const subjectArt = 'assets/art/subject.svg';

  /// 单元缩略图的完整资源路径；目录未登记缩略图时回退学科主插画。
  /// [exists] 供调用方按资源清单判断文件是否存在，缺文件同样回退。
  String thumbAsset(int chapter, {bool Function(String path)? exists}) {
    final t = unit(chapter).thumb;
    if (t.isEmpty) return subjectArt;
    final path = '$root$t';
    return (exists == null || exists(path)) ? path : subjectArt;
  }

  int get unitCount => units.length;

  /// 单元，[chapter] 从 1 起。
  CatalogUnit unit(int chapter) => units[chapter - 1];

  /// 课键前缀，如 `ch01`（沿用旧进度键，换册时由 PH-IN-22 带版本迁移）。
  String unitKey(int chapter) => unit(chapter).code;

  /// 关卡 id 所在单元号（从 1 起）；未登记返回 null。
  int? chapterOfLevel(String levelId) {
    for (var i = 0; i < units.length; i++) {
      if (units[i].levels.any((l) => l.id == levelId)) return i + 1;
    }
    return null;
  }

  /// 关卡入口显示名：单元前缀 + 关卡名；未登记的关卡原样返回。
  String levelDisplayLabel(String levelId, String entryLabel) {
    final ch = chapterOfLevel(levelId);
    final prefix = ch == null ? '' : unit(ch).chapterLabel;
    return prefix.isEmpty ? entryLabel : '$prefix $entryLabel';
  }

  /// 单元是否需要先通过 [chapter] 之前的 Boss：返回需通过的单元号。
  List<int> unlockChapters(int chapter) => [
    for (final code in unit(chapter).unlockAfter)
      units.indexWhere((u) => u.code == code) + 1,
  ];
}
