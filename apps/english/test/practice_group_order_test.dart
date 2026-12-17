import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/practice_group_order.dart';

GroupItem g(String id, String form, String point) =>
    GroupItem(id: id, form: form, point: point);

int longestRun(List<GroupItem> xs) {
  var best = 0;
  var run = 0;
  String? prev;
  for (final x in xs) {
    run = x.form == prev ? run + 1 : 1;
    prev = x.form;
    if (run > best) best = run;
  }
  return best;
}

void main() {
  test('同一题型连续不超过 3 题，且不丢题', () {
    final items = [
      for (var i = 0; i < 6; i++) g('a$i', 'pick', 'w$i'),
      for (var i = 0; i < 3; i++) g('b$i', 'listen', 'w$i'),
    ];
    final out = arrangeGroup(items);
    expect(out.length, items.length);
    expect(out.map((e) => e.id).toSet(), items.map((e) => e.id).toSet());
    expect(longestRun(out), lessThanOrEqualTo(maxRun));
  });

  test('已满足时保持原顺序', () {
    final items = [
      g('1', 'pick', 'a'),
      g('2', 'listen', 'a'),
      g('3', 'pick', 'b'),
    ];
    expect(arrangeGroup(items).map((e) => e.id), ['1', '2', '3']);
  });

  test('全是同一题型时无解，原样返回不抛异常', () {
    final items = [for (var i = 0; i < 5; i++) g('$i', 'pick', 'w')];
    expect(arrangeGroup(items).map((e) => e.id), ['0', '1', '2', '3', '4']);
  });

  test('空列表', () => expect(arrangeGroup(const []), isEmpty));

  test('找出只有一种题型的知识点', () {
    final items = [
      g('1', 'pick', 'a'),
      g('2', 'listen', 'a'),
      g('3', 'pick', 'b'),
    ];
    expect(singleFormPoints(items), ['b']);
  });
}
