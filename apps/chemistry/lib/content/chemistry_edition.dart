import 'package:shared/animation/animation.dart';

// 教材版本上下文（C-IN-18，依据 S-54-a 契约 docs/architecture/shared/textbook-edition-contract.md）。
// 资源路径 = assets/<版本>/<册>/…；代码里的数据路径与知识点 id 前缀都由这里拼出，
// 换版本、换册只改这里的上下文（由入口传入）与数据目录，不改各加载器。

/// 当前册的上下文。
class ChemistryEdition {
  const ChemistryEdition({
    required this.edition,
    required this.volume,
    required this.idPrefix,
  });

  /// 版本码，如 rj（人教版）。
  final String edition;

  /// 册码，如 g9a（九年级上册）。
  final String volume;

  /// 知识点与课 id 前缀，含末尾点号（现册沿用旧 id，契约第 4 节：旧 id 不强制改写）。
  final String idPrefix;

  /// 本册资源根目录，即 pubspec 声明的路径。
  String get assetRoot => 'assets/$edition/$volume';

  /// 现册：人教版九年级上册。
  static const ChemistryEdition rjG9a = ChemistryEdition(
    edition: 'rj',
    volume: 'g9a',
    idPrefix: 'chemistry.g9.v1.',
  );

  /// 当前册；入口按 hub 传入的 edition/volume 设置。
  static ChemistryEdition current = rjG9a;

  /// 恢复默认册（测试用）。
  static void reset() => current = rjG9a;
}

/// 本册内数据文件的完整资源路径，如 `chemistryAssetPath('data/x.json')`。
String chemistryAssetPath(String relative) =>
    '${ChemistryEdition.current.assetRoot}/$relative';

/// 完整 id 去掉本册前缀，得到 `u02.k001` 形式的短 id。
String chemistryShortId(String fullId) {
  final p = ChemistryEdition.current.idPrefix;
  return fullId.startsWith(p) ? fullId.substring(p.length) : fullId;
}

/// 短 id（`u02.k001`）加上本册前缀。
String chemistryFullId(String shortId) =>
    '${ChemistryEdition.current.idPrefix}$shortId';

/// 动画/插画资源键 `chemistry.<版本>.<册>.<后缀>`（H-14）；换版本、换册时键随上下文变化，素材不冲突。
/// 例：`chemistryAnimationKey('c1.beaker_fix')` -> `chemistry.rj.g9a.c1.beaker_fix`。
AnimationKey chemistryAnimationKey(String suffix) {
  final e = ChemistryEdition.current;
  return AnimationKey('chemistry.${e.edition}.${e.volume}.$suffix');
}
