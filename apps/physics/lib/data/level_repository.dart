// 数据层：从资源包读取关卡数据，交给 [ChoiceLevelLoader] 解析（沿用英语 UnitRepository 的做法）。
import '../core/physics_assets.dart';
import 'package:flutter/services.dart' show AssetBundle;

import 'choice_level.dart';

class LevelRepository {
  const LevelRepository(this.bundle, {this.loader = const ChoiceLevelLoader()});

  static String get indexAsset => physicsData('levels.json');

  final AssetBundle bundle;
  final ChoiceLevelLoader loader;

  Future<List<LevelIndexEntry>> loadIndex() async =>
      loader.parseIndex(await bundle.loadString(indexAsset, cache: false));

  Future<ChoiceLevel> loadLevel(LevelIndexEntry entry) async =>
      loader.parseLevel(await bundle.loadString(entry.asset, cache: false));
}
