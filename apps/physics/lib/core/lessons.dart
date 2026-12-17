// 物理按课组织（PH-IN-8 设计、PH-IN-10 接入、PH-IN-21 目录数据化）：单元（章）→ 课（节）→ 该课掌握步骤。
// 单元、课名、关卡与课的对应都来自 `assets/<版本>/<册>/catalog.json`（S-54-a 契约），代码不写死课本内容。
import 'dart:convert';

import 'physics_assets.dart';

/// 目录里的一个关卡登记：所在课与额外入口课（合并题库在其余课的入口）。
class CatalogLevel {
  const CatalogLevel({
    required this.id,
    required this.lesson,
    this.extraLessons = const [],
  });

  final String id;
  final int lesson;
  final List<int> extraLessons;
}

/// 目录里的一个单元（章）。
class CatalogUnit {
  const CatalogUnit({
    required this.code,
    required this.title,
    required this.bossLabel,
    required this.lessons,
    this.levels = const [],
    this.slices = const {},
    this.unlockAfter,
  });

  final String code;
  final String title;
  final String bossLabel;

  /// 各课标题，下标 0 为第 1 节。
  final List<String> lessons;
  final List<CatalogLevel> levels;

  /// 旧闯关（P1–P4）关卡 id → 所在课。
  final Map<String, int> slices;

  /// 通过哪一章（从 1 起）的 Boss 后开放；空表示按顺序（上一章，第 1 章始终开放）。
  final int? unlockAfter;
}

/// 本册目录（`catalog.json`）。
class PhysicsCatalog {
  const PhysicsCatalog(this.units, {this.edition = '', this.volume = ''});

  final String edition;
  final String volume;
  final List<CatalogUnit> units;

  int get unitCount => units.length;

  CatalogUnit unit(int chapter) => units[chapter - 1];

  /// 章名，如「第三章 物态变化」。
  String chapterName(int chapter) => unit(chapter).title;

  int lessonCount(int chapter) => unit(chapter).lessons.length;

  /// 课名（不含「第 N 节」）。[lesson] 从 1 起。
  String lessonName(int chapter, int lesson) =>
      unit(chapter).lessons[lesson - 1];

  /// 课标题，如「第 3 节 运动的快慢」。
  String lessonTitle(int chapter, int lesson) =>
      '第 $lesson 节 ${lessonName(chapter, lesson)}';

  /// 关卡 id → 所在课；未登记返回 null。
  int? levelLesson(String levelId) => _level(levelId)?.lesson;

  /// 合并题库在其余各课的入口。
  List<int> levelExtraLessons(String levelId) =>
      _level(levelId)?.extraLessons ?? const [];

  /// 关卡 id → 所在单元（章，从 1 起）；未登记返回 null。
  int? levelChapter(String levelId) {
    for (var i = 0; i < units.length; i++) {
      if (units[i].levels.any((l) => l.id == levelId)) return i + 1;
    }
    return null;
  }

  CatalogLevel? _level(String id) {
    for (final u in units) {
      for (final l in u.levels) {
        if (l.id == id) return l;
      }
    }
    return null;
  }

  /// 旧闯关 id → (章, 课)。
  (int, int)? sliceLesson(String sliceId) {
    for (var i = 0; i < units.length; i++) {
      final l = units[i].slices[sliceId];
      if (l != null) return (i + 1, l);
    }
    return null;
  }

  /// 该章是否开放：按目录 `unlockAfter`，缺省为上一章 Boss 已通过。
  bool unitUnlocked(int chapter, Set<int> bossesPassed) {
    if (chapter <= 1) return true;
    final after = unit(chapter).unlockAfter ?? chapter - 1;
    return bossesPassed.contains(after);
  }

  static PhysicsCatalog parse(String raw) {
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return PhysicsCatalog(
      edition: (m['edition'] as String?) ?? '',
      volume: (m['volume'] as String?) ?? '',
      [
        for (final u in (m['units'] as List).cast<Map<String, dynamic>>())
          CatalogUnit(
            code: u['code'] as String,
            title: u['title'] as String,
            bossLabel: u['bossLabel'] as String,
            lessons: [
              for (final l
                  in (u['lessons'] as List).cast<Map<String, dynamic>>())
                l['title'] as String,
            ],
            levels: [
              for (final l
                  in ((u['levels'] as List?) ?? const [])
                      .cast<Map<String, dynamic>>())
                CatalogLevel(
                  id: l['id'] as String,
                  lesson: l['lesson'] as int,
                  extraLessons: ((l['extraLessons'] as List?) ?? const [])
                      .cast<int>(),
                ),
            ],
            slices: {
              for (final e in ((u['slices'] as Map?) ?? const {}).entries)
                e.key as String: e.value as int,
            },
            unlockAfter: u['unlockAfter'] as int?,
          ),
      ],
    );
  }
}

final Map<String, PhysicsCatalog> _catalogCache = {};

String _catalogCacheKey(String? edition, String? volume) =>
    '${edition ?? ''}/${volume ?? ''}';

/// 已读过的目录（同一进程内再次进入学科不必再等读取）；未读过返回 null。
PhysicsCatalog? cachedPhysicsCatalog(String? edition, String? volume) =>
    _catalogCache[_catalogCacheKey(edition, volume)];

/// 预置默认册目录（edition、volume 为空时使用）；测试与启动预热用。
void primePhysicsCatalog(PhysicsCatalog catalog) {
  _catalogCache[_catalogCacheKey(null, null)] = catalog;
  activeCatalog = catalog;
}

/// 读取 `assets/editions.json` 指定（或默认）册的 `catalog.json`。
/// [edition]、[volume] 未知或未 published 时回落到默认册（契约 2.2）。
Future<PhysicsCatalog> loadPhysicsCatalog({
  Future<String> Function(String asset) read = loadPhysicsString,
  String? edition,
  String? volume,
}) async {
  final ed =
      jsonDecode(await read('assets/editions.json')) as Map<String, dynamic>;
  String? find(String? e, String? v) {
    for (final x in (ed['editions'] as List).cast<Map<String, dynamic>>()) {
      if (x['code'] != e) continue;
      for (final g in (x['grades'] as List).cast<Map<String, dynamic>>()) {
        for (final vol in (g['volumes'] as List).cast<Map<String, dynamic>>()) {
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
      find(ed['defaultEdition'] as String, ed['defaultVolume'] as String)!;
  final cat = PhysicsCatalog.parse(await read('assets/$path'));
  _catalogCache[_catalogCacheKey(edition, volume)] = cat;
  return cat;
}

/// 当前使用的目录：入口读到目录后设置；进度里旧闯关 id 到课的映射、学习数据遍历等无法传参处使用。
PhysicsCatalog? activeCatalog;

/// 课键，如 `ch01-l3`（设计第 4 节）。旧键格式保留（进度兼容，迁移见 PH-IN-25）。
String lessonKey(int chapter, int lesson) =>
    'ch${chapter.toString().padLeft(2, '0')}-l$lesson';

/// 步骤键：`<课键>:<步骤 id>`，如 `ch01-l3:p2`。
String lessonStepKey(int chapter, int lesson, String stepId) =>
    '${lessonKey(chapter, lesson)}:$stepId';
