import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/treasure_match_round.dart';

List<MatchWord> _pool([int n = 12]) => [
  for (var i = 0; i < n; i++) MatchWord('w$i', '词$i'),
];

void main() {
  test('两站：先听音 5 个、再看词 4 个，目标不重复，每站摆 9 张图', () {
    final r = TreasureMatchRound(pool: _pool(), seed: 3);
    expect(r.phases.map((p) => p.mode), [TreasureMode.hear, TreasureMode.read]);
    expect(r.phases[0].targets.length, 5);
    expect(r.phases[1].targets.length, 4);
    final all = [...r.phases[0].targets, ...r.phases[1].targets];
    expect(all.map((w) => w.en).toSet().length, 9);
    for (final p in r.phases) {
      expect(p.tiles.length, 9);
      expect(p.tiles.map((w) => w.en).toSet().length, 9);
      for (final t in p.targets) {
        expect(p.tiles.contains(t), isTrue);
      }
    }
  });

  test('点错盖上不扣分；错满两次亮出正确那张；点对挖出宝石并往下', () {
    final r = TreasureMatchRound(pool: _pool(), seed: 1);
    final target = r.target;
    final wrong = r.phase.tiles.firstWhere((w) => w != target);
    expect(r.pick(wrong.en), TreasurePick.wrong);
    expect(r.isCovered(wrong.en), isTrue);
    expect(r.pick(wrong.en), TreasurePick.ignored);
    expect(r.hinting, isFalse);
    final wrong2 = r.phase.tiles.firstWhere(
      (w) => w != target && !r.isCovered(w.en),
    );
    expect(r.pick(wrong2.en), TreasurePick.wrong);
    expect(r.hinting, isTrue);
    expect(r.pick(target.en), TreasurePick.right);
    expect(r.foundCount, 1);
    expect(r.firstTryCorrect, 0);
    expect(r.hinting, isFalse);
    expect(r.isCovered(wrong.en), isFalse);
  });

  test('整局一次点对：9 颗宝石，一次就对 9 个，结束', () {
    final r = TreasureMatchRound(pool: _pool(), seed: 7);
    while (!r.finished) {
      expect(r.pick(r.target.en), TreasurePick.right);
    }
    expect(r.foundCount, 9);
    expect(r.firstTryCorrect, 9);
    expect(r.learned.length, 9);
  });

  test('同一个种子摆法一样，不同种子摆法不同', () {
    String sig(int s) => TreasureMatchRound(
      pool: _pool(),
      seed: s,
    ).phases.map((p) => p.tiles.map((w) => w.en).join(',')).join('|');
    expect(sig(5), sig(5));
    expect(sig(5) == sig(6), isFalse);
  });

  test('词不够抛错；json 适配只收单元词表里有的词', () {
    expect(() => TreasureMatchRound(pool: _pool(8)), throwsArgumentError);
    final words = treasureWordsFromJson(
      {
        'units': {
          'unit1': {
            'words': ['ear', 'eye', 'nope', 'ear'],
          },
        },
      },
      {'ear': '耳朵', 'eye': '眼睛'},
      'unit1',
    );
    expect(words.map((w) => w.en), ['ear', 'eye']);
    expect(treasureWordsFromJson({}, {}, 'unit9'), isEmpty);
  });
}
