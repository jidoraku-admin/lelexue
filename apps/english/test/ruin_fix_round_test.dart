import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/ruin_fix_round.dart';

RuinSlab _slab() => const RuinSlab(
  id: 's',
  title: 't',
  lines: ['A?', 'B.', 'C?', 'D.'],
  gaps: [1, 3],
  distractors: ['X.'],
);

void main() {
  test('放对补上缺口、放错只记一次错不亮答案、补完才能下一块', () {
    final r = RuinFixRound([_slab(), _slab()], seed: 1);
    expect(r.selectedGap, 1);
    expect(r.candidates.toSet(), {'B.', 'D.', 'X.'});
    expect(r.place('X.'), RuinPick.wrong);
    expect(r.place('D.'), RuinPick.wrong, reason: 'D. 属于另一个缺口');
    expect(r.wrongOnSlab, 2);
    expect(r.filled(1), isNull);
    expect(r.place('B.'), RuinPick.correct);
    expect(r.selectedGap, 3);
    r.next();
    expect(r.index, 0, reason: '没补完不能进下一块');
    r.selectGap(3);
    expect(r.place('D.'), RuinPick.correct);
    expect(r.slabDone, isTrue);
    expect(r.cleanCount, 0);
    r.next();
    expect(r.index, 1);
  });

  test('一次修好的石板才算干净', () {
    final r = RuinFixRound([_slab()]);
    r.place('B.');
    r.place('D.');
    r.next();
    expect(r.finished, isTrue);
    expect(r.cleanCount, 1);
  });

  test('六个单元数据：每单元 3 块石板、缺口合法、干扰句不等于缺句', () {
    final data = jsonDecode(
      File('assets/data/pep/ruin_fix.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (var u = 1; u <= 6; u++) {
      final slabs = ruinSlabsFromJson(data, 'unit$u');
      expect(slabs.length, 3, reason: 'U$u');
      for (final s in slabs) {
        expect(s.gaps.length, inInclusiveRange(1, 2));
        final answers = [for (final g in s.gaps) s.lines[g]];
        expect(s.distractors, isNotEmpty);
        for (final d in s.distractors) {
          expect(s.lines.contains(d), isFalse, reason: '${s.id} 干扰句 $d 已在石板上');
        }
        expect(
          {...answers, ...s.distractors}.length,
          answers.length + s.distractors.length,
        );
      }
    }
  });
}
