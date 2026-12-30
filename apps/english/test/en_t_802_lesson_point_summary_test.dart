import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/item_result.dart';
import 'package:lelexue_english/domain/kp_codes.dart';
import 'package:lelexue_english/domain/lesson_point_summary.dart';

KpCodes _codes() => KpCodes.fromJson(
  jsonDecode(File('assets/data/pep/kp-idmap.json').readAsStringSync())
      as Map<String, dynamic>,
  jsonDecode(File('assets/data/pep/kp-terms.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('课末按知识点小结：学会了 / 还需再练 / 再练几题就能确认', () {
    final items = [
      [
        const ItemResult('ear', firstTry: true),
        const ItemResult('eye', firstTry: true),
        const ItemResult('mouth', firstTry: true),
        const ItemResult('hand', firstTry: true),
        // 打招呼 Hello / Hi：只做了 2 题
        const ItemResult('Hello', firstTry: true),
        const ItemResult('Hi', firstTry: false),
      ],
      [
        // 点词成句 My name is …：3 题错 2 题
        const ItemResult('My name is Sarah.', firstTry: false),
        const ItemResult("I'm Mike.", firstTry: false),
        const ItemResult('My name is Amy.', firstTry: true),
      ],
    ];
    final s = lessonPointSummary(items, _codes(), unitNo: 'u01');
    final byTitle = {for (final i in s) i.title: i.explanation};
    expect(byTitle['身体部位词'], contains('已掌握'));
    expect(byTitle['打招呼'], contains('再练几题'));
    expect(byTitle['说名字与自我介绍'], contains('还需再练'));
  });
}
