import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-11-a2（语文-16）：第 1 单元偏旁逐字核对。
/// 参照表为人工逐字核对结果（字 -> 偏旁），
/// 放在 test/verify_refs/<册>/radicals_unit1.json，不写进 Dart。
void main() {
  final verified = (jsonDecode(
    File('test/verify_refs/$defaultChineseVolume/radicals_unit1.json')
        .readAsStringSync(),
  ) as Map)
      .cast<String, String>();
  final data = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final card = data['stepB_cardplay'] as Map;
  final falling = data['stepC_falling'] as Map;
  final entries = <Map>[
    card['start'] as Map,
    ...(card['hand'] as List).cast<Map>(),
    ...(falling['targets'] as List).cast<Map>(),
    ...(falling['distractors'] as List).cast<Map>(),
  ];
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

  test('每个条目的偏旁与核对表一致', () {
    for (final e in entries) {
      expect(verified[e['char']], isNotNull, reason: '${e['char']} 不在核对表');
      expect(e['radical'], verified[e['char']], reason: '${e['char']} 偏旁不符');
    }
  });

  test('条目字属于所标课次的生字', () {
    for (final e in entries) {
      expect(
        lessonChars[e['lesson']],
        contains(e['char']),
        reason: '${e['char']} 不属第 ${e['lesson']} 课',
      );
    }
  });

  test('下落题目标字偏旁一致，干扰项偏旁不同', () {
    final q = falling['question'] as String;
    final want = RegExp('「(.+)」').firstMatch(q)!.group(1);
    for (final t in (falling['targets'] as List).cast<Map>()) {
      expect(t['radical'], want);
    }
    for (final d in (falling['distractors'] as List).cast<Map>()) {
      expect(d['radical'], isNot(want));
    }
  });
}
