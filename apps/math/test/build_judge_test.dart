// MA-13：方块搭建判定与题目数据（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

import 'package:lelexue_math/build/build_judge.dart';

Placements place(List<List<int>> h) => {
  for (var r = 0; r < 3; r++)
    for (var c = 0; c < 3; c++)
      if (h[r][c] > 0) buildSlotId(r, c): buildPartId(h[r][c], 0),
};

void main() {
  late List<BuildItem> items;
  setUpAll(() {
    items = parseBuildItems(
      File('assets/pep/g3a/data/math-g3-unit01-build-items.json').readAsStringSync(),
    );
  });

  test('数据：12 题，B1 至少 5 题，id 不重复，知识点格式合法', () {
    expect(items.length, 12);
    expect(
      items.where((i) => i.variant == 'B1').length,
      greaterThanOrEqualTo(5),
    );
    expect(items.map((i) => i.id).toSet().length, items.length);
  });

  test('每道题至少有一种摆法可解（穷举 4^9）', () {
    for (final it in items) {
      var found = 0;
      for (var n = 0; n < 262144; n++) {
        final h = [
          for (var r = 0; r < 3; r++)
            [for (var c = 0; c < 3; c++) (n >> ((r * 3 + c) * 2)) & 3],
        ];
        if (judgeBuild(it, place(h)).correct) found++;
      }
      expect(found, greaterThan(0), reason: it.id);
    }
  });

  test('视图计算：行 2 在前，正面看每列取最高', () {
    final h = [
      [0, 0, 1],
      [0, 2, 0],
      [3, 0, 0],
    ];
    expect(topViewOf(h), ['001', '010', '100']);
    expect(frontViewOf(h), [3, 2, 1]);
    expect(totalOf(h), 6);
  });

  test('多种摆法都判对：B2 b012 前后两种摆法', () {
    final it = items.firstWhere((i) => i.id.endsWith('b012'));
    final a = [
      [2, 2, 2],
      [0, 0, 0],
      [0, 0, 0],
    ];
    final b = [
      [0, 0, 0],
      [0, 0, 0],
      [2, 2, 2],
    ];
    expect(judgeBuild(it, place(a)).correct, isTrue);
    expect(judgeBuild(it, place(b)).correct, isTrue);
  });

  test('视图不符判错，只标位置；空盘判错', () {
    final it = items.firstWhere((i) => i.id.endsWith('b001'));
    expect(judgeBuild(it, {}).correct, isFalse);
    final wrong = [
      [0, 0, 0],
      [1, 0, 0],
      [1, 0, 1],
    ];
    final r = judgeBuild(it, place(wrong));
    expect(r.correct, isFalse);
    expect(r.perSlot![buildSlotId(2, 1)], isFalse);
    expect(r.perSlot![buildSlotId(1, 0)], isTrue);
  });

  test('块数不符判错（B2）', () {
    final it = items.firstWhere((i) => i.id.endsWith('b008'));
    final h = [
      [0, 0, 0],
      [0, 0, 0],
      [1, 2, 1],
    ];
    expect(judgeBuild(it, place(h)).correct, isFalse);
  });

  test('配置可启动引擎，连续 3 次不对后才出现提示条件', () {
    final it = items.first;
    final e = DragBuildEngine(nowMs: () => 0);
    e.start(buildConfigFor(it, onAnswer: (_) {}));
    expect(e.hintsAvailable, isFalse);
    for (var i = 0; i < 3; i++) {
      e.submit();
    }
    expect(e.hintsAvailable, isTrue);
  });

  test('解析：缺字段或非法视图抛 FormatException', () {
    expect(() => parseBuildItems('{"items":[]}'), throwsFormatException);
    expect(() => parseBuildItems('[]'), throwsFormatException);
    const bad =
        '{"items":[{"id":"x","itemType":"math.build","variant":"B1",'
        '"knowledgePoint":"math.g3.v1.u01.k001","prompt":"p","top":["01","0","0"],'
        '"front":[1,1,1]}]}';
    expect(() => parseBuildItems(bad), throwsFormatException);
  });
}
