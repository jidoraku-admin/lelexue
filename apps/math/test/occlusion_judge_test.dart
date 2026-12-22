// MA-13 B3：被挡住块位判定与题目数据（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/occlusion_judge.dart';

void main() {
  late List<OcclusionItem> items;
  setUpAll(() {
    items = parseOcclusionItems(
      File('assets/pep/g3a/data/math-g3-unit01-occlusion-items.json')
          .readAsStringSync(),
    );
  });

  test('数据：6 题，id 不重复，每题都有被挡住的块', () {
    expect(items.length, 6);
    expect(items.map((i) => i.id).toSet().length, 6);
    for (final it in items) {
      expect(hiddenCellsOf(it.heights), isNotEmpty, reason: it.id);
    }
  });

  test('前 1 后 2：只有后面第 1 层被挡住', () {
    expect(hiddenCellsOf(items[1].heights), {occlusionCellId(0, 0, 1)});
  });

  test('台阶 1、2、3：后两格的低层被挡，最高层露出', () {
    expect(hiddenCellsOf(items[3].heights), {
      occlusionCellId(1, 0, 1),
      occlusionCellId(0, 0, 1),
      occlusionCellId(0, 0, 2),
    });
  });

  test('判定：全对、标错、漏标', () {
    final it = items[0];
    final hidden = hiddenCellsOf(it.heights);
    expect(judgeOcclusion(it, hidden).correct, isTrue);
    final wrong = judgeOcclusion(it, {occlusionCellId(2, 1, 1)});
    expect(wrong.correct, isFalse);
    expect(wrong.wrongMarks, {occlusionCellId(2, 1, 1)});
    expect(wrong.missed, 1);
    expect(judgeOcclusion(it, {}).missed, hidden.length);
  });

  test('解析：非法数据抛 FormatException', () {
    expect(() => parseOcclusionItems('{"items":[]}'), throwsFormatException);
    const noHidden =
        '{"items":[{"id":"a","itemType":"math.build","variant":"B3",'
        '"knowledgePoint":"math.g3.v1.u01.k005","prompt":"p",'
        '"heights":[[1,0,0],[0,0,0],[0,0,0]]}]}';
    expect(() => parseOcclusionItems(noHidden), throwsFormatException);
  });

  group('R9 补变化', () {
    late List<OcclusionItem> more;
    setUpAll(() {
      more = parseOcclusionItems(
        File('assets/pep/g3a/data/math-g3-unit01-occlusion-more-items.json')
            .readAsStringSync(),
      );
    });

    test('数据：≥12 题，id 不重复，与旧文件也不重复，含三种目标', () {
      expect(more.length, greaterThanOrEqualTo(12));
      final all = [...items, ...more].map((i) => i.id);
      expect(all.toSet().length, all.length);
      expect(more.map((i) => i.goal).toSet(), OcclusionGoal.values.toSet());
      expect(items.every((i) => i.goal == OcclusionGoal.match), isTrue);
    });

    test('枚举：3×3 内最少／最多块数与数据 targetBlocks 一致', () {
      for (final it in more.where((i) => i.goal != OcclusionGoal.match)) {
        final r = blockRange(it.frontView!, it.leftView!)!;
        final want = it.goal == OcclusionGoal.minBlocks ? r.min : r.max;
        expect(it.targetBlocks, want, reason: it.id);
      }
      expect(blockRange([1, 1, 1], [1, 1, 1]), (min: 3, max: 9));
    });

    test('矛盾的视图无解；数据不自洽抛 FormatException', () {
      // 正面最高 3、左面最高 1：没有一格能放 3 层。
      expect(blockRange([3, 0, 0], [1, 1, 1]), isNull);
      String one(String extra) =>
          '{"items":[{"id":"a","itemType":"math.build","variant":"B3",'
          '"knowledgePoint":"math.g3.v1.u01.k005","prompt":"p",$extra}]}';
      expect(
        () => parseOcclusionItems(
          one(
            '"goal":"minBlocks","frontView":[3,0,0],"leftView":[1,1,1],"targetBlocks":3',
          ),
        ),
        throwsFormatException,
      );
      expect(
        () => parseOcclusionItems(
          one(
            '"goal":"maxBlocks","frontView":[1,1,1],"leftView":[1,1,1],"targetBlocks":8',
          ),
        ),
        throwsFormatException,
      );
      expect(
        () => parseOcclusionItems(one('"goal":"nope"')),
        throwsFormatException,
      );
    });

    test('判定：视图符合且块数等于目标才对', () {
      final it = more.firstWhere((i) => i.goal == OcclusionGoal.minBlocks);
      final bad = judgeStack(it, [
        for (var r = 0; r < 3; r++) [3, 3, 3],
      ]);
      expect(bad.viewsOk, isFalse);
      expect(bad.correct, isFalse);
      final empty = judgeStack(it, [
        for (var r = 0; r < 3; r++) [0, 0, 0],
      ]);
      expect(empty.correct, isFalse);
    });
  });
}
