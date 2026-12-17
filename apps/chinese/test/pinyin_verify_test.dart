import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-11-a1（语文-15）：第 1 单元字与拼音配对的拼音逐字核对。
/// 参照表为人工逐字核对结果（第 1 单元生字，带调拼音），
/// 放在 test/verify_refs/<册>/pinyin_unit1.json，不写进 Dart。
void main() {
  final verified = (jsonDecode(
    File('test/verify_refs/$defaultChineseVolume/pinyin_unit1.json')
        .readAsStringSync(),
  ) as Map)
      .cast<String, String>();
  final data = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final pairs = ((data['stepA_match'] as Map)['pairs'] as List).cast<Map>();
  final chars = jsonDecode(
    File(testUnit1CharsPath).readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessonChars = <int, Set<String>>{
    for (final l in (chars['lessons'] as List).cast<Map>())
      l['lesson'] as int: {
        ...(l['chars'] as List).cast<String>(),
        ...((l['gridChars'] as List?) ?? const []).cast<String>(),
      },
  };

  test('每个配对字的拼音与核对表一致', () {
    for (final p in pairs) {
      expect(verified[p['char']], isNotNull, reason: '${p['char']} 不在核对表');
      expect(p['pinyin'], verified[p['char']], reason: '${p['char']} 拼音不符');
    }
  });

  test('配对字属于所标课次的生字', () {
    for (final p in pairs) {
      expect(
        lessonChars[p['lesson']],
        contains(p['char']),
        reason: '${p['char']} 不属第 ${p['lesson']} 课',
      );
    }
  });
}
