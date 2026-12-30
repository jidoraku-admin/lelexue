import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

// 题库按服务端细码重标：每道练习题都带 knowledgePoints，编码都在 kp-idmap 里。
void main() {
  final idmap = jsonDecode(
    File('../../docs/data/chinese-g3a-kp-idmap.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final valid = {
    for (final e in idmap['map'] as List) (e as Map)['serviceId'] as String,
  };
  // 兼容统一名与带册码旧名（#8846 改名前后）。
  File file(String name) {
    final f = File('$testVolumeDir/$name');
    return f.existsSync()
        ? f
        : File(
            '$testVolumeDir/${name.replaceFirst('chinese-', 'chinese-g3a-')}',
          );
  }

  Object? read(String name) => jsonDecode(file(name).readAsStringSync());

  void check(Object? o, String where, List<int> n) {
    expect(o, isA<Map>(), reason: where);
    final kps = ((o as Map)['knowledgePoints'] as List?)?.cast<String>();
    expect(kps, isNotNull, reason: '$where 没有 knowledgePoints');
    expect(kps!.length, 1, reason: where);
    expect(valid.contains(kps.first), isTrue, reason: '$where ${kps.first}');
    n[0]++;
  }

  test('单元题库与词语接龙每题都有细码', () {
    final n = [0];
    for (var u = 1; u <= 8; u++) {
      final d = read('chinese-unit$u.json') as Map<String, dynamic>;
      for (final p in (d['stepA_match'] as Map)['pairs'] as List) {
        check(p, 'u$u match', n);
      }
      final cp = d['stepB_cardplay'] as Map;
      check(cp['start'], 'u$u start', n);
      for (final c in cp['hand'] as List) {
        check(c, 'u$u hand', n);
      }
      for (final t in (d['stepC_falling'] as Map)['targets'] as List) {
        check(t, 'u$u falling', n);
      }
      for (final k in ['stepSentenceFill', 'stepTransfer', 'stepD_reading']) {
        for (final q in (d[k] as Map)['questions'] as List) {
          check(q, 'u$u $k', n);
        }
      }
      final w =
          read('chinese-unit$u-wordchain-items.json') as Map<String, dynamic>;
      for (final it in w['items'] as List) {
        check(it, 'u$u wordchain', n);
      }
    }
    expect(n[0], greaterThan(1500));
  });

  test('课后题、找茬、字词组、园地每项都有细码，课后题挂课后点', () {
    final n = [0];
    final ac = read('chinese-after-class-items.json') as Map<String, dynamic>;
    for (final l in ac['lessons'] as List) {
      for (final it in (l as Map)['items'] as List) {
        check(it, 'ac l${l['lesson']}', n);
        expect(
          (it['knowledgePoints'] as List).first,
          startsWith('chinese.g3.v1.u${l['unit'].toString().padLeft(2, '0')}.'),
        );
      }
    }
    final spot = read('chinese-spot-items.json') as Map<String, dynamic>;
    for (final u in spot['units'] as List) {
      for (final it in (u as Map)['items'] as List) {
        check(it, 'spot', n);
      }
    }
    final tp =
        read('chinese-textbook-point-items.json') as Map<String, dynamic>;
    for (final g in tp['groups'] as List) {
      check(g, 'tp', n);
    }
    for (var u = 1; u <= 8; u++) {
      final f = File('$testVolumeDir/chinese-garden-unit$u.json');
      if (!f.existsSync()) continue;
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final g in d['groups'] as List) {
        check(g, 'garden$u', n);
      }
    }
    expect(n[0], greaterThan(300));
  });
}
