import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';

import '../domain/lesson_learn.dart';
import '../domain/unit_data.dart';
import '../domain/word_chain_session.dart';
import 'asset_paths.dart';

/// 单元数据的资源键，按单元编号生成（0009、0024：应用按单元加载，不写死单元）。
/// 作为依赖被 hub 引用时，资源键带包前缀；独立运行或测试时不带前缀。
List<String> unitAssetKeys(
  int unit, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-unit$unit.json',
  edition: edition,
  volume: volume,
);

/// 读取第 [unit] 单元数据。依次尝试 [unitAssetKeys]，都失败时抛出最后一个错误。
Future<ChineseUnitData> loadUnitData(
  int unit, [
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  Object? lastError;
  for (final key in unitAssetKeys(unit, edition: edition, volume: volume)) {
    try {
      final raw = await b.loadString(key);
      return ChineseUnitData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FlutterError catch (e) {
      lastError = e;
    }
  }
  throw lastError!;
}

/// 词语接龙题文件的资源键（CH-11-b3 数据，CH-07-b 加载）。
List<String> wordChainAssetKeys(
  int unit, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-unit$unit-wordchain-items.json',
  edition: edition,
  volume: volume,
);

/// 读取第 [unit] 单元的词语接龙题。
Future<List<WordChainRound>> loadWordChainRounds(
  int unit, [
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  Object? lastError;
  for (final key in wordChainAssetKeys(
    unit,
    edition: edition,
    volume: volume,
  )) {
    try {
      final raw = await b.loadString(key);
      return parseWordChainRounds(jsonDecode(raw) as Map<String, dynamic>);
    } on FlutterError catch (e) {
      lastError = e;
    }
  }
  throw lastError!;
}

/// 第 [unit] 单元学习数据的资源键（CH-66-b/c）。
List<String> learnAssetKeys(
  int unit, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-learn-unit$unit.json',
  edition: edition,
  volume: volume,
);

/// 读取第 [unit] 单元学习数据；没有该单元数据时返回 null（不拦练习）。
Future<UnitLearn?> loadUnitLearn(
  int unit, [
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  for (final key in learnAssetKeys(unit, edition: edition, volume: volume)) {
    try {
      return UnitLearn.fromJson(
        jsonDecode(await b.loadString(key)) as Map<String, dynamic>,
      );
    } catch (_) {}
  }
  return null;
}
