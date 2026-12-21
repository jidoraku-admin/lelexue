import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';

import '../domain/char_build_data.dart';
import 'asset_paths.dart';

/// 第 [unit] 单元字卡拆字拼字题文件的资源键（CH-86 要求页 01）。
List<String> charBuildAssetKeys(
  int unit, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-unit$unit-charbuild-items.json',
  edition: edition,
  volume: volume,
);

/// 读取第 [unit] 单元的拼字题；依次尝试各资源键。
Future<List<CharBuildItem>> loadCharBuildItems(
  int unit, [
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  Object? lastError;
  for (final key in charBuildAssetKeys(unit, edition: edition, volume: volume)) {
    try {
      return parseCharBuildItems(
        jsonDecode(await b.loadString(key)) as Map<String, dynamic>,
      );
    } on FlutterError catch (e) {
      lastError = e;
    }
  }
  throw lastError!;
}
