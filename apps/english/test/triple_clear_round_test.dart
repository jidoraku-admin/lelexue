import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/match_clear_round.dart';
import 'package:lelexue_english/domain/triple_clear_adapter.dart';
import 'package:lelexue_english/domain/triple_clear_round.dart';

List<MatchPair> _pairs(int n) => [
  for (var i = 0; i < n; i++)
    MatchPair(id: 'w$i', en: 'w$i', zh: '词$i', img: 'i$i', audioId: 'a$i'),
];

void main() {
  test('第一关 3 组共 9 张，词图音各一', () {
    final r = TripleClearRound(pairs: _pairs(6));
    expect(r.cards.length, 9);
    expect(r.totalGroups, 3);
    for (final id in r.cards.map((c) => c.pairId).toSet()) {
      final ks = r.cards.where((c) => c.pairId == id).map((c) => c.kind);
      expect(ks.toSet().length, 3);
    }
  });

  test('只能取每堆最上面一张', () {
    final r = TripleClearRound(pairs: _pairs(3));
    final under = r.piles.first.first;
    expect(r.pick(under), TripleMove.ignored);
    expect(r.pick(r.pickable.first), TripleMove.picked);
  });

  test('三张同组取齐即消，全清完成且不会输', () {
    final r = TripleClearRound(pairs: _pairs(3), seed: 4);
    var guard = 0;
    while (!r.isFinished && guard++ < 100) {
      r.pick(r.hint ?? r.pickable.first);
    }
    expect(r.isFinished, isTrue);
    expect(r.clearedGroups, 3);
    expect(r.learned.length, 3);
  });

  test('托盘满了不算失败，可放回原堆', () {
    final r = TripleClearRound(
      pairs: _pairs(6),
      groups: 6,
      trayCapacity: 3,
      pileCount: 6,
      seed: 1,
    );
    final ids = <String>{};
    for (final i in List.of(r.pickable)) {
      if (ids.add(r.cards[i].pairId)) r.pick(i);
      if (r.tray.length == 3) break;
    }
    expect(r.tray.length, 3);
    final other = r.pickable.firstWhere((i) => !r.tray.contains(i));
    expect(r.pick(other), TripleMove.full);
    final t = r.tray.first;
    expect(r.putBack(t), TripleMove.putBack);
    expect(r.pickable, contains(t));
    expect(r.isFinished, isFalse);
  });

  test('词不足时报错；适配器只取有图的词', () {
    expect(() => TripleClearRound(pairs: _pairs(2)), throwsArgumentError);
    final json = <String, dynamic>{
      'units': {
        'u1': {
          'pairs': [
            {'en': 'a', 'zh': '甲', 'img': 'x'},
            {'en': 'b', 'zh': '乙'},
            {'en': 'c', 'zh': '丙', 'img': 'z'},
          ],
        },
      },
    };
    expect(tripleClearFromJson(json, 'u1'), isNull);
    expect(tripleClearFromJson(json, 'u1', groups: 2)!.length, 2);
    expect(tripleClearFromJson(json, 'nope'), isNull);
  });
}
