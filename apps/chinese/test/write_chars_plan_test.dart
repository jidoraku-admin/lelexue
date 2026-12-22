import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';

import 'volume_paths.dart';

// CH-95：写字表 250 字逐课归属；各课 writeChars 只含本课写字表字且有字卡，缺卡字列入缺口。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final plan = _json('$testDocsDataDir/chinese-g3a-write-chars.json');
  final lessons = (plan['lessons'] as Map).cast<String, dynamic>();

  test('归属表：250 字不重不漏，略读课不设听写', () {
    final all = lessons.values
        .map((v) => (v as Map)['writeChars'] as String)
        .join()
        .split('');
    expect(all.length, 250);
    expect(all.toSet().length, 250);
    for (final k in ['3', '7', '9', '10', '13', '19', '26']) {
      expect((lessons[k] as Map)['writeChars'], '');
    }
  });

  test('各课 writeChars 与归属表一致：在本课写字表内、有字卡，缺卡字不进听写', () {
    var inDictation = 0;
    for (var u = 1; u <= 8; u++) {
      final unit = UnitLearn.fromJson(
        _json('$testVolumeDir/chinese-learn-unit$u.json'),
      );
      for (final l in unit.lessons) {
        final p = lessons['${l.lesson}'] as Map;
        final write = (p['writeChars'] as String).split('');
        final missing = (p['missingCards'] as String).split('');
        expect(l.writeChars.toSet().length, l.writeChars.length);
        for (final c in l.writeChars) {
          expect(write, contains(c), reason: '第 ${l.lesson} 课 $c');
          expect(
            l.charCards.containsKey(c),
            isTrue,
            reason: '第 ${l.lesson} 课 $c',
          );
          expect(missing, isNot(contains(c)));
        }
        expect(
          l.writeChars.length,
          write.where((c) => !missing.contains(c) && c.isNotEmpty).length,
          reason: '第 ${l.lesson} 课：有卡的写字表字都应进听写',
        );
        inDictation += l.writeChars.length;
      }
    }
    expect(inDictation, plan['inDictation']);
  });
}
