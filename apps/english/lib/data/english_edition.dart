/// 当前使用的教材版本与册（决定 0082：版本是数据层，换版本、换册只换数据）。
///
/// 版本与册来自 assets/editions.json（契约 S-54-a 第 1.3 节），代码里不写死版本码与册码：
/// 入口（[buildSubjectEntry] / main）与测试（flutter_test_config.dart）在使用前调用
/// [ensureEnglishVolume] 选定册；未选定就读路径会抛 [StateError]，不会悄悄落到某一册。
///
/// 路径约定：
/// - 缺省册沿用现有位置 `assets/data/<版本>/`、`assets/learn/<版本>/`（不整体搬迁资源）；
/// - 其他册按契约放在 `assets/<版本>/<册>/data/`、`assets/<版本>/<册>/learn/` 等目录。
library;

import '../domain/boss_decoration.dart';

/// 已选定的版本与册。
class EnglishVolume {
  const EnglishVolume({
    required this.edition,
    required this.volume,
    required this.isDefault,
  });

  final String edition;
  final String volume;

  /// 是否 editions.json 的缺省册（沿用旧资源位置与旧进度键）。
  final bool isDefault;

  @override
  bool operator ==(Object other) =>
      other is EnglishVolume &&
      other.edition == edition &&
      other.volume == volume;

  @override
  int get hashCode => Object.hash(edition, volume);
}

EnglishVolume? _current;

/// 当前册；未选定时抛错（见库注释）。
EnglishVolume get englishVolume =>
    _current ?? (throw StateError('英语尚未选定版本与册：入口须先调用 ensureEnglishVolume'));

/// 是否已选定册（测试与入口判断用）。
bool get englishVolumeSelected => _current != null;

/// 仅供 english_editions.dart 与测试设置当前册。
void setEnglishVolume(EnglishVolume v) => _current = v;

/// 测试用：清除选定。
void resetEnglishVolume() => _current = null;

/// 当前版本码（即缺省册的数据目录名）。
String get englishEditionDir => englishVolume.edition;

/// 在 [base]（assets/data 或 assets/learn 等 assets 下的第一级目录）下，取当前册的数据目录。
String englishEditionBase(String base) {
  final v = englishVolume;
  if (v.isDefault) return '$base/${v.edition}';
  final kind = base.startsWith('assets/') ? base.substring(7) : base;
  return 'assets/${v.edition}/${v.volume}/$kind';
}

/// 不按册区分的旧位置文件（如 assets/data/lesson_play.json、assets/audio/audio_index.json）：
/// 缺省册读旧位置；其他册读自己目录下的同名文件（[kind] 为 data、audio 等），没有就是没有，
/// 不混入缺省册的内容。
String englishVolumeFile(String legacyPath, String kind, String name) {
  final v = englishVolume;
  if (v.isDefault) return legacyPath;
  return 'assets/${v.edition}/${v.volume}/$kind/$name';
}

/// 进度键里的册前缀：缺省册为空串（沿用旧键，旧进度照常可读），其他册为 `<版本>.<册>.`。
String englishProgressScope() {
  final v = englishVolume;
  return v.isDefault ? '' : '${v.edition}.${v.volume}.';
}

/// 语音索引（audio_index.json）的资源路径；非缺省册读自己目录下的索引，不混入缺省册。
String englishAudioIndexPath() => englishVolumeFile(
  'assets/audio/audio_index.json',
  'audio',
  'audio_index.json',
);

/// 语音文件相对 assets/ 的路径（[file] 为索引里登记的文件名，如 hello.wav）。
String englishAudioAssetPath(String file) {
  final v = englishVolume;
  return v.isDefault ? 'audio/$file' : '${v.edition}/${v.volume}/audio/$file';
}

/// 当前册第一个单元的数据文件路径（没有传单元路径的独立页面与测试用；正常入口都会传）。
String firstUnitAssetPath() =>
    '${englishEditionBase('assets/data')}/unit1.json';

/// 当前册各单元的 Boss 固定奖励（由 index.json 的 bossDecorations 填入）。
List<BossReward> englishBossRewards = const [];

/// 当前册声明有「新学讲解」概念动画的单元数据路径（由 index.json 的 concepts 填入）。
Set<String> englishConceptUnitAssets = const {};
