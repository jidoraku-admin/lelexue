import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/crossword_round.dart';

void main() {
  const apple = CrossWord(word: 'apple', zh: '苹果');
  const pen = CrossWord(word: 'pen', zh: '钢笔');
  const cap = CrossWord(word: 'cap', zh: '帽子');

  test('排版：竖词穿过主干共用字母，列互不相邻', () {
    final p = layoutCrossword([pen, apple, cap])!;
    expect(p.first.word, apple);
    expect(p.first.across, isTrue);
    for (final v in p.skip(1)) {
      expect(v.across, isFalse);
    }
    final cols = [for (final v in p.skip(1)) v.col];
    for (var i = 0; i < cols.length; i++) {
      for (var j = i + 1; j < cols.length; j++) {
        expect((cols[i] - cols[j]).abs() > 1, isTrue);
      }
    }
  });

  test('排不出交叉返回 null', () {
    expect(layoutCrossword([apple]), isNull);
    expect(
      layoutCrossword([apple, const CrossWord(word: 'dog', zh: '狗')]),
      isNull,
    );
  });

  test('填字：错字母不推进，拼完全部结算', () {
    final p = layoutCrossword([apple, pen])!;
    final r = CrosswordRound(p);
    expect(r.put('z'), CrossMove.wrong);
    expect(r.filled, isEmpty);
    var last = CrossMove.ignored;
    var guard = 0;
    while (!r.isFinished && guard++ < 50) {
      last = r.put(r.letters[r.nextCell!]!);
    }
    expect(last, CrossMove.finished);
    expect(r.learned.length, 2);
    expect(r.put('a'), CrossMove.ignored);
  });

  test('crosswordFrom：过滤非字母与重复', () {
    final p = crosswordFrom([
      (en: 'apple', zh: '苹果'),
      (en: 'apple', zh: '苹果'),
      (en: 'ice cream', zh: '冰淇淋'),
      (en: 'pen', zh: '钢笔'),
    ]);
    expect(p, isNotNull);
    expect(p!.length, 2);
  });
}
