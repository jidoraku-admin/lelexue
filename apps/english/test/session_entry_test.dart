import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/session_entry.dart';
import 'package:lelexue_english/domain/unit.dart';

Level _l(String id, Stage s) =>
    Level(id: id, stage: s, title: id, questions: const [], passRate: 0.8);

void main() {
  final path = [
    _l('a', Stage.word),
    _l('b', Stage.sentence),
    _l('r', Stage.review),
  ];

  test('新学：返回第一个未通过的已解锁关', () {
    final p = Progress();
    expect(nextLearnLevel(path, p)?.id, 'a');
    p.stars['a'] = 1;
    expect(nextLearnLevel(path, p)?.id, 'b');
  });

  test('新学：首关被锁时返回 null；全部通过时不选复习关', () {
    expect(nextLearnLevel(path, Progress(), firstLevelLocked: true), isNull);
    final p = Progress();
    p.stars['a'] = 1;
    p.stars['b'] = 1;
    expect(nextLearnLevel(path, p), isNull);
  });

  test('复习：复习关无题或不存在时返回 null', () {
    final p = Progress();
    p.stars['a'] = 1;
    p.stars['b'] = 1;
    expect(reviewLevel(path, p), isNull);
    expect(reviewLevel([_l('a', Stage.word)], p), isNull);
  });
}
