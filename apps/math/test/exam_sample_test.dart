import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/exam_hall.dart';
import 'package:lelexue_math/units/final_map.dart' show PlayKind;

String _asset() =>
    File('assets/pep/g3a/data/math-g3-exam-specs.json').readAsStringSync();

String _one(String pick, {String th = '0.67'}) =>
    '{"units":[{"unitId":"u","passThreshold":$th,"recapHint":"h","picks":[$pick]}]}';

const _okPick =
    '{"knowledgePoint":"math.g3.v1.u01.k001","source":"choice","count":2,"itemFrom":0,"itemTo":3}';

void main() {
  final specs = parseExamSpecs(_asset());

  test('资产覆盖第 1–7 单元，且每份都能抽样', () {
    expect(specs.length, 7);
    for (final s in specs) {
      final qs = sampleExam(s, Random(1));
      expect(qs.length, s.total);
    }
  });

  test('同种子抽样相同，不同种子可不同；同一 pick 内不重复', () {
    final s = specs.first;
    expect(sampleExam(s, Random(7)), sampleExam(s, Random(7)));
    final spec = parseExamSpecs(_one(_okPick)).single;
    final qs = sampleExam(spec, Random(3));
    expect(qs.map((q) => q.itemIndex).toSet().length, 2);
  });

  test('count 超出题库量抛 FormatException', () {
    const bad =
        '{"knowledgePoint":"math.g3.v1.u01.k001","source":"choice","count":4,"itemFrom":0,"itemTo":3}';
    expect(() => parseExamSpecs(_one(bad)), throwsFormatException);
  });

  test('非法数据：玩法、阈值、知识点', () {
    expect(
      () => parseExamSpecs(_one(_okPick.replaceFirst('choice', 'nope'))),
      throwsFormatException,
    );
    expect(() => parseExamSpecs(_one(_okPick, th: '0')), throwsFormatException);
    expect(
      () => parseExamSpecs(_one(_okPick.replaceFirst('math.g3.v1.u01.k001', 'x'))),
      throwsFormatException,
    );
  });

  test('通过阈值边界：刚好过、少一题不过', () {
    final spec = parseExamSpecs(_one(_okPick, th: '0.5')).single;
    expect(spec.total, 2);
    expect(examPassLine(spec), 1);
    final spec3 = specs.first; // 2 题 × 0.67 → ceil(1.34)=2（MA-69：遮挡题已移出）
    expect(examPassLine(spec3), 2);
  });

  test('第 1 单元规则：含操作玩法，选择题只作小检查', () {
    final u1 = specs.firstWhere((s) => s.unitId == 'math.g3.v1.u01');
    expect(u1.picks.where((p) => p.source != PlayKind.choice).length, 1);
  });
}
