// 物理目录数据化（PH-IN-21，按共通 S-54-a 契约）：
// 单元、课名、关卡与课的映射、入口步骤、Boss 都读自 `assets/<版本>/<册>/catalog.json`，
// 代码不再写死版本、册别、章课内容。换版本、换册只换数据与 pubspec 资源目录。
import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'physics_assets.dart';

/// 版本总表路径（契约 1.3）。
const physicsEditionsAsset = 'assets/editions.json';

/// 入口步骤：`slice`（第一章式分关）、`levels`（章内数据关卡占位）、`page`（按注册表名取页面）。
class CatalogStep {
  const CatalogStep({
    required this.type,
    this.lesson = 0,
    this.title = '',
    this.page,
    this.slice,
    this.asset,
    this.key,
  });

  final String type;
  final int lesson;
  final String title;
  final String? page;
  final String? slice;
  final String? asset;
  final String? key;
}

/// 数据关卡在目录中的归属：主课与额外入口课。
class CatalogLevel {
  const CatalogLevel(this.id, this.lesson, this.extraLessons);

  final String id;
  final int lesson;
  final List<int> extraLessons;
}

class CatalogUnit {
  const CatalogUnit({
    required this.code,
    required this.title,
    required this.lessons,
    required this.learnAsset,
    required this.levels,
    required this.steps,
    required this.bossTitle,
    required this.bossPage,
  });

  final String code;
  final String title;

  /// 各课标题，下标 0 为第 1 节。
  final List<String> lessons;
  final String? learnAsset;
  final List<CatalogLevel> levels;
  final List<CatalogStep> steps;
  final String bossTitle;
  final String bossPage;
}

class PhysicsCatalog {
  const PhysicsCatalog({
    required this.edition,
    required this.volume,
    required this.units,
  });

  final String edition;
  final String volume;
  final List<CatalogUnit> units;

  /// 当前册目录；入口读取后设置，页面与测试同步读取。
  static PhysicsCatalog? _current;

  static PhysicsCatalog get current {
    final c = _current;
    if (c == null) {
      throw StateError('物理目录尚未加载：先调用 PhysicsCatalog.load');
    }
    return c;
  }

  static bool get isLoaded => _current != null;

  static set current(PhysicsCatalog c) => _current = c;

  int get unitCount => units.length;

  /// 章（从 1 起）→ 单元。
  CatalogUnit unit(int chapter) => units[chapter - 1];

  /// 章内课标题（不含序号），[lesson] 从 1 起。
  String lessonName(int chapter, int lesson) =>
      unit(chapter).lessons[lesson - 1];

  /// 关卡 id → 所在章（从 1 起）；不在目录中返回 null。
  int? chapterOfLevel(String levelId) {
    for (var i = 0; i < units.length; i++) {
      if (units[i].levels.any((l) => l.id == levelId)) return i + 1;
    }
    return null;
  }

  CatalogLevel? level(String levelId) {
    for (final u in units) {
      for (final l in u.levels) {
        if (l.id == levelId) return l;
      }
    }
    return null;
  }

  /// 第一章式分关（slice）所在课，供旧进度映射。
  Map<String, int> get sliceLessons => {
    for (final u in units)
      for (final s in u.steps)
        if (s.type == 'slice') s.slice!: s.lesson,
  };

  static PhysicsCatalog parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return PhysicsCatalog(
      edition: j['edition'] as String,
      volume: j['volume'] as String,
      units: [
        for (final u in (j['units'] as List).cast<Map<String, dynamic>>())
          CatalogUnit(
            code: u['code'] as String,
            title: u['title'] as String,
            lessons: [
              for (final l in (u['lessons'] as List).cast<Map<String, dynamic>>())
                l['title'] as String,
            ],
            learnAsset: u['learn'] as String?,
            levels: [
              for (final l
                  in ((u['levels'] as List?) ?? const []).cast<Map<String, dynamic>>())
                CatalogLevel(
                  l['id'] as String,
                  l['lesson'] as int,
                  ((l['extraLessons'] as List?) ?? const []).cast<int>(),
                ),
            ],
            steps: [
              for (final s
                  in ((u['steps'] as List?) ?? const []).cast<Map<String, dynamic>>())
                CatalogStep(
                  type: s['type'] as String,
                  lesson: (s['lesson'] as int?) ?? 0,
                  title: (s['title'] as String?) ?? '',
                  page: s['page'] as String?,
                  slice: s['slice'] as String?,
                  asset: s['asset'] as String?,
                  key: s['key'] as String?,
                ),
            ],
            bossTitle: (u['boss'] as Map<String, dynamic>)['title'] as String,
            bossPage: (u['boss'] as Map<String, dynamic>)['page'] as String,
          ),
      ],
    );
  }

  /// 读取版本总表，再读默认（或指定且已发布）册的目录，并设为当前目录。
  /// 未知或未发布的 [edition]/[volume] 回落到默认册（契约 2.2）。
  static Future<PhysicsCatalog> load({
    String? edition,
    String? volume,
    AssetBundle? bundle,
  }) async {
    Future<String> read(String path) =>
        bundle?.loadString(path, cache: false) ?? loadPhysicsString(path);
    final ed = jsonDecode(await read(physicsEditionsAsset))
        as Map<String, dynamic>;
    String? find(String e, String v) {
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
        (edition != null && volume != null ? find(edition, volume) : null) ??
        find(ed['defaultEdition'] as String, ed['defaultVolume'] as String)!;
    final c = parse(await read('assets/$path'));
    _current = c;
    return c;
  }
}
