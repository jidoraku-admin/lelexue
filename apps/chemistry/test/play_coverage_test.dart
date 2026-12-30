// C-IN-281：64 粗点 × 3 星「玩法累计计分作答次数」，不足 5 次的必须仍有三选一入口。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/fragment_words_model.dart';
import 'package:lelexue_chemistry/content/play_coverage.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/content/triple_match_model.dart';

void main() {
  test('playScoredCount：同点同星级三类玩法作答数相加，≥5 才算覆盖', () {
    const pours = <PourLevel>[];
    expect(
      playScoredCount(
        'x',
        1,
        pours: pours,
        fragments: const [],
        triples: const [],
      ),
      0,
    );
    expect(
      playCovers(
        'x',
        1,
        pours: pours,
        fragments: const [],
        triples: const [],
      ),
      isFalse,
    );
  });

  test('64 粗点×3 星：各点各星级的玩法计分作答数（打印表，供审计对照）', () {
    final dir = 'assets/rj/g9a/data';
    final pours = <PourLevel>[
      for (final f in Directory(dir).listSync().whereType<File>())
        if (f.path.contains('chemistry_pour_sort'))
          ...parsePourLevels(f.readAsStringSync()),
    ];
    final frags = <FragmentLevel>[
      for (final f in Directory(dir).listSync().whereType<File>())
        if (f.path.contains('chemistry_fragment_words'))
          ...parseFragmentLevels(f.readAsStringSync()),
    ];
    final trips = <TripleLevel>[
      for (final f in Directory(dir).listSync().whereType<File>())
        if (f.path.contains('chemistry_triple_match'))
          ...parseTripleLevels(f.readAsStringSync()),
    ];
    final kps = {
      for (final p in pours) p.knowledgePointId,
      for (final f in frags) f.knowledgePointId,
      for (final t in trips) t.knowledgePointId,
    }.toList()
      ..sort();
    final low = <String>[];
    for (final kp in kps) {
      for (final lv in [1, 2, 3]) {
        final n = playScoredCount(kp, lv,
            pours: pours, fragments: frags, triples: trips);
        if (n > 0 && n < kPlayCoverMin) low.add('$kp $lv★=$n');
      }
    }
    // ignore: avoid_print
    print('玩法作答数 1–4 次（这些点星级的三选一入口会恢复）：${low.length} 个\n${low.join('\n')}');
    expect(kps, isNotEmpty);
  });
}
