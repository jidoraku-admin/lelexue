import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

/// CH-93：教材识字表（P109–110）蓝色多音字在字卡里按教材读法，不用字典读法。
/// 依据 docs/planning/textbook-alignment/chinese.md 第 259 行。
void main() {
  const expected = <String, String>{
    '假': 'jià',
    '骨': 'gū',
    '啦': 'lā',
    '参': 'shēn',
    '臂': 'bei', // 第 6 单元（胳臂）
    '兴': 'xīng',
    '呢': 'ní',
    '系': 'xì', // 第 4 单元
    '等': 'děng', // 第 3 单元
    '少': 'shào', // 第 4 单元（PR #5463 补卡）
    '冲': 'chòng',
    '处': 'chǔ',
    '角': 'jué',
    '吗': 'má', // 第 3 单元（第 10 课）
    '应': 'yīng', // 第 4 单元（第 12 课，答应 dā·yīng）
    '几': 'jī', // 第 3 单元（第 9 课）
    '还': 'huán', // 第 8 单元（第 26 课）
  };

  test('蓝色多音字字卡读音与教材一致', () {
    final seen = <String>{};
    for (var u = 1; u <= 8; u++) {
      final f = File('$testVolumeDir/chinese-learn-unit$u.json');
      if (!f.existsSync()) continue;
      void walk(Object? o) {
        if (o is Map) {
          final cards = o['charCards'];
          if (cards is Map) {
            cards.forEach((k, v) {
              if (expected.containsKey(k) && !(k == '臂' && u == 1)) {
                seen.add(k as String);
                expect((v as Map)['pinyin'], expected[k], reason: '$k 第 $u 单元');
              }
            });
          }
          for (final v in o.values) {
            walk(v);
          }
        } else if (o is List) {
          for (final v in o) {
            walk(v);
          }
        }
      }

      walk(jsonDecode(f.readAsStringSync()));
    }
    expect(seen, expected.keys.toSet());
  });

  test('字音配对里 吗、骨、臂 与教材蓝字读法一致', () {
    final want = [
      (3, '吗', 'má'),
      (4, '骨', 'gū'),
      (4, '冲', 'chòng'),
      (6, '臂', 'bei'),
      (7, '哩', 'lī'),
    ];
    for (final (u, c, py) in want) {
      final d = jsonDecode(
        File('$testVolumeDir/chinese-unit$u.json').readAsStringSync(),
      );
      final pairs = (d['stepA_match']['pairs'] as List).cast<Map>();
      final hit = pairs.where((p) => p['char'] == c).toList();
      expect(hit, isNotEmpty, reason: '$c 第 $u 单元配对');
      for (final p in hit) {
        expect(p['pinyin'], py, reason: '$c 配对');
      }
    }
  });
}
