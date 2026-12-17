// 物理版本与册别清单（PH-IN-21，S-54-a 契约）：由 editions.json 给出可用的「版本 + 册」及其目录文件。
// 入口按 edition/volume 解析目录路径；未知或未 published 的版本册回落默认册。
import 'dart:convert';

class EditionVolume {
  const EditionVolume(this.edition, this.volume, this.catalog, this.published);
  final String edition;
  final String volume;
  final String catalog;
  final bool published;
}

class PhysicsEditions {
  PhysicsEditions._(this.defaultEdition, this.defaultVolume, this.volumes);

  static const editionsAsset = 'assets/data/editions.json';

  final String defaultEdition;
  final String defaultVolume;
  final List<EditionVolume> volumes;

  static PhysicsEditions parse(String source) {
    final m = jsonDecode(source) as Map<String, dynamic>;
    final vs = <EditionVolume>[
      for (final e in (m['editions'] as List).cast<Map<String, dynamic>>())
        for (final v in (e['volumes'] as List).cast<Map<String, dynamic>>())
          EditionVolume(
            e['code'] as String,
            v['code'] as String,
            v['catalog'] as String,
            v['status'] == 'published',
          ),
    ];
    return PhysicsEditions._(
      m['defaultEdition'] as String,
      m['defaultVolume'] as String,
      vs,
    );
  }

  EditionVolume? _find(String? edition, String? volume) {
    for (final v in volumes) {
      if (v.published && v.edition == edition && v.volume == volume) return v;
    }
    return null;
  }

  /// 目录文件路径；[edition]/[volume] 缺省、未知或未 published 时回落默认册。
  String catalogAsset(String? edition, String? volume) {
    final hit =
        _find(edition ?? defaultEdition, volume ?? defaultVolume) ??
        _find(defaultEdition, defaultVolume);
    if (hit == null) {
      throw StateError('editions.json 缺少已发布的默认版本册');
    }
    return hit.catalog;
  }
}
