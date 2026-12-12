import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dedupe_check.dart';

void main() {
  const src = DedupeItem(
    stem: 'Wu Yifan says Hello to Mike in the morning at school.',
    options: ['Hello', 'Goodbye', 'Thanks'],
  );

  List<DedupeReason> reasons(DedupeItem q, List<DedupeItem> s) =>
      checkDuplicate(q, s).map((h) => h.reason).toList();

  test('原创题通过', () {
    const q = DedupeItem(
      stem: 'Which word do you say when you meet a friend?',
      options: ['Hi', 'Bye', 'Sorry'],
    );
    expect(checkDuplicate(q, [src]), isEmpty);
  });

  test('连续 8 词相同命中，7 词不命中（忽略大小写与标点）', () {
    const eight = DedupeItem(
      stem: 'Look: SAYS hello to mike in the morning at!',
    );
    expect(reasons(eight, [src]), contains(DedupeReason.sharedRun));
    const seven = DedupeItem(
      stem: 'says hello to mike in the morning, then play',
    );
    expect(reasons(seven, [src]), isNot(contains(DedupeReason.sharedRun)));
  });

  test('选项完全相同（顺序无关）命中；只换一个词命中', () {
    const same = DedupeItem(
      stem: 'Pick one.',
      options: ['Thanks', 'Hello', 'Goodbye'],
    );
    expect(reasons(same, [src]), contains(DedupeReason.sameOptions));
    const a = DedupeItem(stem: 'x', options: ['good morning to you', 'bye']);
    const b = DedupeItem(stem: 'y', options: ['good morning to all', 'bye']);
    expect(reasons(a, [b]), contains(DedupeReason.sameOptions));
  });

  test('选项不同不命中', () {
    const q = DedupeItem(stem: 'Pick one.', options: ['Hi', 'Bye', 'Sorry']);
    expect(reasons(q, [src]), isNot(contains(DedupeReason.sameOptions)));
  });

  test('只换人名或数字的同句式命中', () {
    const s = DedupeItem(
      stem: 'Mike has 3 red apples and Amy has 5 green pears.',
    );
    const q = DedupeItem(
      stem: 'Tom has 4 red apples and Sam has 9 green pears.',
    );
    expect(reasons(q, [s]), contains(DedupeReason.sameStructure));
  });

  test('换了实词的不算同句式', () {
    const s = DedupeItem(stem: 'Mike has 3 red apples.');
    const q = DedupeItem(stem: 'Tom has 4 blue books.');
    expect(reasons(q, [s]), isNot(contains(DedupeReason.sameStructure)));
  });

  test('命中返回来源序号', () {
    const q = DedupeItem(stem: 'says hello to mike in the morning at school');
    final hits = checkDuplicate(q, [const DedupeItem(stem: 'unrelated'), src]);
    expect(hits.first.sourceIndex, 1);
  });
}
