import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/exam_gloss.dart';
import 'package:lelexue_english/domain/sentence_blocks_adapter.dart';

// EN-T-600：考场结算每一项「点开看」要有释义，不能只重复词名。
void main() {
  test('6 个单元的拼词、拼句、摆放内容都能给出释义', () {
    const base = 'assets/data/pep';
    final place = jsonDecode(
      File('$base/listen_place.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final key in ['unit1', 'unit2', 'unit3', 'unit4', 'unit5', 'unit6']) {
      final u = jsonDecode(
        File('$base/$key.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      String gloss(String n) => examLearnedExplanation(
        n,
        unitJson: u,
        listenPlaceJson: place,
        unitKey: key,
      );
      for (final w in u['words'] as List) {
        final g = gloss('${(w as Map)['en']}');
        expect(g, contains('「'), reason: '$key 词 ${w['en']}：$g');
      }
      for (final it in sentenceBlocksItemsFromUnitJson(u, count: 99)) {
        final g = gloss(it.sentence);
        expect(g.startsWith('本场考场里'), isFalse, reason: '$key 句 ${it.sentence}');
      }
      final slots =
          ((place['units'] as Map)[key] as Map?)?['slots'] as List? ?? const [];
      for (final s in slots) {
        final g = gloss('${(s as Map)['label']}');
        expect(g.startsWith('本场考场里'), isFalse, reason: '$key 物 ${s['label']}');
      }
    }
  });
}
