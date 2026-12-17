// CH-06-b：句中选词只依赖传入的单元数据，不依赖第 1 单元的具体内容（0025 第 2 条）。

import 'volume_paths.dart';

import 'dart:io';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/domain/sentence_fill_adapter.dart';

/// 只提供第 2 单元键的假资源包，内容用第 1 单元文件代替。
class _Unit2Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw UnimplementedError(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key != '$testVolumeDir/chinese-unit2.json') {
      throw FlutterError('Unable to load asset: $key');
    }
    return File('$testVolumeDir/chinese-unit1.json').readAsStringSync();
  }
}

void main() {
  test('按第 2 单元编号加载的数据生成句中选词与变体题：题目只来自传入数据', () async {
    final data = await loadUnitData(2, _Unit2Bundle());
    final fill = buildSentenceFillConfig(data, (_) {});
    final transfer = buildTransferConfig(data, (_) {});
    expect(fill.questions, isNotEmpty);
    expect(fill.questions.length, data.sentenceFills.length);
    expect(transfer.questions.length, data.transferFills.length);
    for (final q in fill.questions) {
      expect(q.options, contains(q.answer));
    }
  });

  test('第 1 单元编号在只有第 2 单元数据时加载失败，不回退', () async {
    expect(loadUnitData(1, _Unit2Bundle()), throwsA(isA<FlutterError>()));
  });
}
