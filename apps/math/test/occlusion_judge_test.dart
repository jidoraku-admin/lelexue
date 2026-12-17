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
}
