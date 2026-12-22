import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/appendix_review_loader.dart';

// C-IN-46：附录Ⅰ 仪器图鉴与第 5–7 单元整理与提升复盘数据校验（测试运行目录为 apps/chemistry）。
void main() {
  test('仪器图鉴：id 唯一、字段非空、含教材附录点名的 7 种仪器', () {
    final raw = File(
      'assets/rj/g9a/data/chemistry_appendix_instruments.json',
    ).readAsStringSync();
    final list = parseAppendixInstruments(raw);
    expect(list.map((i) => i.id).toSet().length, list.length);
    expect(
      list.map((i) => i.name),
      containsAll(['试管', '烧杯', '量筒', '集气瓶', '滴瓶', '铁架台', '漏斗']),
    );
    for (final i in list) {
      expect(i.use, isNotEmpty);
      expect(i.caution, isNotEmpty);
      expect(i.page, matches(RegExp(r'^P19[01]$')));
    }
  });

  test('整理与提升：第 5、6、7 单元各 4 个结构节点，页码对应教材', () {
    final raw = File(
      'assets/rj/g9a/data/chemistry_unit_reviews.json',
    ).readAsStringSync();
    final list = parseUnitReviews(raw);
    expect(list.map((u) => u.unit).toList(), [5, 6, 7]);
    expect(list.map((u) => u.page).toList(), ['P123', 'P151', 'P178']);
    for (final u in list) {
      expect(u.nodes.length, 4);
      for (final n in u.nodes) {
        expect(n.label, isNotEmpty);
        expect(n.summary, isNotEmpty);
      }
    }
  });
}
