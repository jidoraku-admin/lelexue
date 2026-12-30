// 教材版本上下文（C-IN-18，依据 S-54-a 契约 docs/architecture/shared/textbook-edition-contract.md）。
// 资源路径 = assets/<版本>/<册>/…；代码里的数据路径与知识点 id 前缀都由这里拼出，
// 换版本、换册只改这里的上下文（由入口传入）与数据目录，不改各加载器。

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

/// 当前册的上下文。
class ChemistryEdition {
  const ChemistryEdition({
    required this.edition,
    required this.volume,
    required this.idPrefix,
    this.label = '',
  });

  /// 无册时的占位（入口读完 editions.json 之前）。
  static const ChemistryEdition unset = ChemistryEdition(
    edition: '',
    volume: '',
    idPrefix: '',
  );

  /// 页面上显示的册名，如「人教版 · 九年级上册」，来自 editions.json。
  final String label;

  /// 版本码，如 rj（人教版）。
  final String edition;

  /// 册码，如 g9a（九年级上册）。
  final String volume;

  /// 知识点与课 id 前缀，含末尾点号（现册沿用旧 id，契约第 4 节：旧 id 不强制改写）。
  final String idPrefix;

  /// 本册资源根目录，即 pubspec 声明的路径。
  String get assetRoot => 'assets/$edition/$volume';

  /// 缺省册（editions.json 的 defaultEdition/defaultVolume）；入口读完 editions.json 后设置。
  static ChemistryEdition defaultEdition = unset;

  /// 当前册；入口按 hub 传入的 edition/volume 设置。
  static ChemistryEdition current = unset;

  /// 当前册是不是缺省册（缺省册沿用旧进度键，其他册进度键带版本与册）。
  bool get isDefault =>
      defaultEdition.edition.isEmpty ||
      (edition == defaultEdition.edition && volume == defaultEdition.volume);

  /// 恢复缺省册（测试用）。
  static void reset() => current = defaultEdition;
}

/// editions.json 里的一个已发布的册。
class ChemistryVolumeInfo {
  const ChemistryVolumeInfo({
    required this.edition,
    required this.volume,
    required this.idPrefix,
    required this.label,
    required this.catalog,
  });
  final String edition;
  final String volume;
  final String idPrefix;
  final String label;
  final String catalog;

  ChemistryEdition toEdition() => ChemistryEdition(
    edition: edition,
    volume: volume,
    idPrefix: idPrefix,
    label: label,
  );
}

/// 版本总表（契约 1.3）。只收 published 的册；册名、知识点前缀都来自数据。
class ChemistryEditions {
  const ChemistryEditions({
    required this.defaultEdition,
    required this.defaultVolume,
    required this.volumes,
  });

  final String defaultEdition;
  final String defaultVolume;
  final List<ChemistryVolumeInfo> volumes;

  /// 资源路径，相对 pubspec 根。
  static const String assetPath = 'assets/editions.json';

  static ChemistryEditions parse(String raw) {
    final root = jsonDecode(raw);
    if (root is! Map<String, dynamic>) {
      throw const FormatException('editions.json 根节点必须是对象');
    }
    final out = <ChemistryVolumeInfo>[];
    for (final ed in (root['editions'] as List? ?? const [])) {
      if (ed is! Map<String, dynamic>) continue;
      for (final g in (ed['grades'] as List? ?? const [])) {
        if (g is! Map<String, dynamic>) continue;
        for (final v in (g['volumes'] as List? ?? const [])) {
          if (v is! Map<String, dynamic> || v['status'] != 'published') {
            continue;
          }
          out.add(
            ChemistryVolumeInfo(
              edition: ed['code'] as String,
              volume: v['code'] as String,
              idPrefix: (v['idPrefix'] as String?) ?? '',
              label: '${ed['name']} · ${g['name']}${v['name']}',
              catalog: v['catalog'] as String,
            ),
          );
        }
      }
    }
    final de = root['defaultEdition'];
    final dv = root['defaultVolume'];
    if (de is! String || dv is! String) {
      throw const FormatException('缺 defaultEdition/defaultVolume');
    }
    if (!out.any((v) => v.edition == de && v.volume == dv)) {
      throw const FormatException('缺省册未发布');
    }
    return ChemistryEditions(
      defaultEdition: de,
      defaultVolume: dv,
      volumes: out,
    );
  }

  ChemistryVolumeInfo get defaultInfo => volumes.firstWhere(
    (v) => v.edition == defaultEdition && v.volume == defaultVolume,
  );

  /// 选出要进的册：null、未发布或不存在时回落缺省册（契约 2.2），不报错。
  ChemistryVolumeInfo resolve(String? edition, String? volume) {
    for (final v in volumes) {
      if (v.edition == edition && v.volume == volume) return v;
    }
    return defaultInfo;
  }

  /// 把缺省册与所选册装入 [ChemistryEdition]。
  ChemistryEdition install(String? edition, String? volume) {
    ChemistryEdition.defaultEdition = defaultInfo.toEdition();
    return ChemistryEdition.current = resolve(edition, volume).toEdition();
  }
}

/// 册还没装入时（hub 成长页等不经入口的读取）装入缺省册；已装入则不动。
Future<void> ensureChemistryEdition(AssetBundle bundle) async {
  if (ChemistryEdition.current.edition.isNotEmpty) return;
  (await loadChemistryEditions(bundle)).install(null, null);
}

Future<ChemistryEditions> loadChemistryEditions(AssetBundle bundle) async =>
    ChemistryEditions.parse(
      await bundle.loadString(ChemistryEditions.assetPath),
    );

/// 进度键的 scope：缺省册沿用旧键（旧进度照常可读），其他册带版本与册，互不串用。
String chemistryProgressScope(String base) {
  final e = ChemistryEdition.current;
  return e.isDefault ? base : '$base.${e.edition}.${e.volume}';
}

/// 目录里的资源路径：以 `assets/` 开头的原样用，否则当作相对本册根目录。
String chemistryResolvePath(String p) =>
    p.startsWith('assets/') ? p : chemistryAssetPath(p);

/// 本册内数据文件的完整资源路径，如 `chemistryAssetPath('data/x.json')`。
String chemistryAssetPath(String relative) =>
    '${ChemistryEdition.current.assetRoot}/$relative';

/// 完整 id 去掉本册前缀，得到 `u02.k001` 形式的短 id。
String chemistryShortId(String fullId) {
  final p = ChemistryEdition.current.idPrefix;
  return fullId.startsWith(p) ? fullId.substring(p.length) : fullId;
}

/// 动画/插画资源键：`chemistry.<版本>.<册>.<本地键>`，换版本、换册时素材不冲突（H-14）。
String chemistryAnimationKeyValue(String local) {
  final e = ChemistryEdition.current;
  return 'chemistry.${e.edition}.${e.volume}.$local';
}

/// 短 id（`u02.k001`）加上本册前缀。
String chemistryFullId(String shortId) =>
    '${ChemistryEdition.current.idPrefix}$shortId';
