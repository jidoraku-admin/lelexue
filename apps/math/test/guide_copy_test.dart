import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';

// MA-05-a：向导「视视」文案核对（定稿文档 docs/product/math-unit01-guide-hints-draft.md 第一节语气约束）。
const _dataPath = '../../docs/data/math-g3-unit01-items.json';
const _pagePath = 'assets/pep/g3a/catalog.json'; // 开场白在目录数据里（MA-49-a）
const _banned = ['你真笨', '又错了', '太笨', '真差'];

void main() {
  test('开场台词沿用「视视」角色', () {
    final src = File(_pagePath).readAsStringSync();
    expect(src.contains('视视：我是视视！'), isTrue);
    for (final w in _banned) {
      expect(src.contains(w), isFalse, reason: w);
    }
  });

  test('30 条提示不含否定学生的说法，也不直接报答案', () {
    final items = parseUnit01Items(File(_dataPath).readAsStringSync());
    expect(items.length, 30);
    for (final i in items) {
      for (final w in _banned) {
        expect(i.hint!.contains(w), isFalse, reason: '${i.id} $w');
      }
      expect(i.hint!.contains('答案是'), isFalse, reason: i.id);
    }
  });
}
