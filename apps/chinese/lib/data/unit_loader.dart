import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';

import '../domain/chinese_unit1_adapter.dart';
import '../domain/mastery.dart';
import '../domain/word_chain_session.dart';

/// 单元数据的资源键，按单元编号生成（0009、0024：应用按单元加载，不写死单元）。
/// 作为依赖被 hub 引用时，资源键带包前缀；独立运行或测试时不带前缀。
List<String> unitAssetKeys(int unit) => [
  'packages/lelexue_chinese/assets/data/chinese-unit$unit.json',
  'assets/data/chinese-unit$unit.json',
];

/// 读取第 [unit] 单元数据。依次尝试 [unitAssetKeys]，都失败时抛出最后一个错误。
Future<ChineseUnitData> loadUnitData(int unit, [AssetBundle? bundle]) async {
  final b = bundle ?? rootBundle;
  Object? lastError;
  for (final key in unitAssetKeys(unit)) {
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
List<String> wordChainAssetKeys(int unit) => [
  'packages/lelexue_chinese/assets/data/chinese-unit$unit-wordchain-items.json',
  'assets/data/chinese-unit$unit-wordchain-items.json',
];

/// 读取第 [unit] 单元的词语接龙题。
Future<List<WordChainRound>> loadWordChainRounds(
  int unit, [
  AssetBundle? bundle,
]) async {
  final b = bundle ?? rootBundle;
  Object? lastError;
  for (final key in wordChainAssetKeys(unit)) {
    try {
      final raw = await b.loadString(key);
      return parseWordChainRounds(jsonDecode(raw) as Map<String, dynamic>);
    } on FlutterError catch (e) {
      lastError = e;
    }
  }
  throw lastError!;
}

/// 读取掌握度与经验规则（CH-IN-1：成长面板接入）。
Future<ChineseMastery> loadMastery([AssetBundle? bundle]) async {
  final b = bundle ?? rootBundle;
  Future<Map<String, dynamic>> read(String name) async {
    Object? lastError;
    for (final key in [
      'packages/lelexue_chinese/mastery-rules/$name',
      'mastery-rules/$name',
    ]) {
      try {
        return jsonDecode(await b.loadString(key)) as Map<String, dynamic>;
      } on FlutterError catch (e) {
        lastError = e;
      }
    }
    throw lastError!;
  }

  return ChineseMastery.fromJson(
    await read('chinese.json'),
    await read('chinese-xp.json'),
  );
}
