import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/read_along_score_adapter.dart';
import 'package:lelexue_english/domain/read_along_score_round.dart';
import 'package:shared/read_along/read_along.dart';

Map<String, dynamic> _json() =>
    jsonDecode(File('assets/data/pep/read_along_score.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  const items = [
    ReadAlongScoreItem(id: 'a', en: 'How are you?', zh: '你好吗？'),
    ReadAlongScoreItem(id: 'b', en: 'Nice to meet you.', zh: '很高兴认识你。'),
  ];

  test('读得像：进入下一句，首次算数', () {
    final r = ReadAlongScoreRound(items);
    expect(r.submit(ReadAlongResult.fromTenths(9)), isTrue);
    expect(r.index, 1);
    expect(r.firstTryCorrect, 1);
  });

  test('最低档可重来不扣分；连续两次最低档自动降档，仍记为学会', () {
    final r = ReadAlongScoreRound(items);
    expect(r.submit(ReadAlongResult.fromTenths(2)), isFalse);
    expect(r.index, 0);
    expect(r.submit(ReadAlongResult.fromTenths(1)), isTrue);
    expect(r.index, 1);
    expect(r.learned.length, 1);
    expect(r.firstTryCorrect, 0);
  });

  test('重来后读像了不算首次，但仍学会；一组结束产出已学内容', () {
    final r = ReadAlongScoreRound(items);
    r.submit(ReadAlongResult.fromTenths(2));
    r.submit(ReadAlongResult.fromTenths(8));
    r.confirmSelf();
    expect(r.finished, isTrue);
    expect(r.firstTryCorrect, 1);
    expect(r.learned.map((e) => e.id), ['a', 'b']);
  });

  for (final unit in ['unit1', 'unit2']) {
    test('数据驱动：$unit 不改代码即可玩', () {
      final list = readAlongScoreItemsFromJson(_json(), unit);
      expect(list, isNotEmpty);
      final r = ReadAlongScoreRound(list);
      while (!r.finished) {
        r.submit(ReadAlongResult.fromTenths(10));
      }
      expect(r.learned.length, list.length);
    });
  }
}
