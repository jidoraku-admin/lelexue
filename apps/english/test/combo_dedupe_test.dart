import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/combo_dedupe.dart';

void main() {
  test('组合键与顺序、重复无关', () {
    expect(comboKey(['b', 'a', 'a']), comboKey(['a', 'b']));
  });
  test('与上一次完全相同判为重复，不同则否', () {
    expect(isSameCombo(['a', 'b'], ['b', 'a']), true);
    expect(isSameCombo(['a', 'b'], ['a', 'c']), false);
    expect(isSameCombo(['a'], null), false);
  });
  test('pickNonRepeating 跳过重复组合', () {
    final r = pickNonRepeating(
      [
        ['a', 'b'],
        ['a', 'c'],
      ],
      ['b', 'a'],
    );
    expect(r, ['a', 'c']);
    expect(
      pickNonRepeating(
        [
          ['a', 'b'],
        ],
        ['a', 'b'],
      ),
      isNull,
    );
  });
  test('ComboHistory 按学生记录，只约束连续两次', () {
    final h = ComboHistory();
    expect(h.allowed('s1', ['a', 'b']), true);
    h.record('s1', ['a', 'b']);
    expect(h.allowed('s1', ['b', 'a']), false);
    expect(h.allowed('s2', ['a', 'b']), true);
    h.record('s1', ['a', 'c']);
    expect(h.allowed('s1', ['a', 'b']), true);
  });
}
