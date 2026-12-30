/// 资源路径集中处（CH-69-c，决定 0082、共通 S-54-a 契约）：
/// 数据放在 `assets/<版本>/<册>/` 下，换版本、换册只换数据，不改代码。
/// 版本、册缺省为当前册（统编版三年级上册），入口签名不变。
library;

/// 缺省版本编码（统编版语文）。
const String defaultChineseEdition = 'tongbian';

/// 缺省册编码（三年级上册）。
const String defaultChineseVolume =
    'g3a'; // edition-contract: legacy 函数默认参数须为常量，测试断言与 editions.json 一致

/// 册目录，不带包前缀，如 `assets/tongbian/g3a`。
String chineseVolumeDir({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => 'assets/$edition/$volume';

/// 册内文件的资源键：先带包前缀（hub 依赖引用），再不带（独立运行与测试）。
List<String> chineseAssetKeys(
  String file, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) {
  final path = '${chineseVolumeDir(edition: edition, volume: volume)}/$file';
  return ['packages/lelexue_chinese/$path', path];
}

/// 册内按「统一文件名」读取的数据文件（换册只换数据，文件名不带册码）：
/// 先找 `chinese-<stem>.json`，再兼容旧的带册码名 `chinese-<volume>-<stem>.json`。
List<String> chineseVolumeFileKeys(
  String stem, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => [
  ...chineseAssetKeys('chinese-$stem.json', edition: edition, volume: volume),
  ...chineseAssetKeys(
    'chinese-$volume-$stem.json',
    edition: edition,
    volume: volume,
  ),
];
