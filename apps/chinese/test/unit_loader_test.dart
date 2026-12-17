import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';

/// 只按键返回文件内容的假资源包；键不存在时抛出 FlutterError，与真实资源包一致。
class _FileBundle extends CachingAssetBundle {
  _FileBundle(this.files);
  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) => throw UnimplementedError(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final path = files[key];
    if (path == null) throw FlutterError('Unable to load asset: $key');
    return File(path).readAsStringSync();
  }
}

void main() {
  test('资源键按单元编号生成，先带包前缀再不带', () {
    expect(unitAssetKeys(1), [
      'packages/lelexue_chinese/assets/tongbian/g3a/chinese-unit1.json',
      'assets/tongbian/g3a/chinese-unit1.json',
    ]);
    expect(unitAssetKeys(2).last, 'assets/tongbian/g3a/chinese-unit2.json');
  });

  test('loadUnitData 按编号读取对应文件', () async {
    final bundle = _FileBundle({
      'assets/tongbian/g3a/chinese-unit1.json':
          'assets/tongbian/g3a/chinese-unit1.json',
    });
    final data = await loadUnitData(1, bundle);
    expect(data.matchPairs, isNotEmpty);
  });

  test('单元编号取自数据的 unit 字段，缺失时按 1，非法值报错', () {
    final base = jsonDecode(
      File('assets/tongbian/g3a/chinese-unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(ChineseUnitData.fromJson(base).unit, 1);
    expect(ChineseUnitData.fromJson({...base, 'unit': 2}).unit, 2);
    expect(ChineseUnitData.fromJson(Map.of(base)..remove('unit')).unit, 1);
    expect(
      () => ChineseUnitData.fromJson({...base, 'unit': 0}),
      throwsA(isA<FormatException>()),
    );
  });

  test('loadUnitData 找不到该单元的文件时抛出错误，不回退到其他单元', () async {
    final bundle = _FileBundle({
      'assets/tongbian/g3a/chinese-unit1.json':
          'assets/tongbian/g3a/chinese-unit1.json',
    });
    await expectLater(loadUnitData(2, bundle), throwsA(isA<FlutterError>()));
  });
}
