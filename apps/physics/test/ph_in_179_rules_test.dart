// PH-IN-179：凸透镜预测错时按物距区间直说成像规律；平面镜「不变」给针对性讲解。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation.dart';
import 'package:lelexue_physics/ch05_lens_image_observation.dart';

void main() {
  final d = parseLensData(
    File('assets/pep/g8a/data/ch05-observation-lens-image.json')
        .readAsStringSync(),
  );
  final f = d.focal;

  test('五个物距区间各有一句规律，且与计算结果一致', () {
    final cases = {
      3 * f: ['大于 2F', '倒立缩小的实像'],
      2 * f: ['等于 2F', '倒立等大的实像'],
      (3 * f) ~/ 2: ['在 F 与 2F 之间', '倒立放大的实像'],
      f: ['等于 F', '不成像'],
      f ~/ 2: ['小于 F', '正立放大的虚像'],
    };
    cases.forEach((obj, w) {
      final r = computeLens(obj, f);
      final text = d.conclusion(false, r, object: obj);
      expect(text, contains(w[0]), reason: '物距 $obj');
      expect(text, contains(w[1]), reason: '物距 $obj');
    });
  });

  test('预测正确时不加规律句', () {
    final r = computeLens(3 * f, f);
    expect(d.conclusion(true, r, object: 3 * f), isNot(contains('所以')));
  });

  test('平面镜「远离镜面像距怎样变」选「不变」：讲具体数字，不是通用句', () {
    final m = parseMirrorData(
      File('assets/pep/g8a/data/ch04-observation-mirror-image.json')
          .readAsStringSync(),
    );
    final q = m.questions.firstWhere((q) => q.q.startsWith('蜡烛远离镜面'));
    final t = q.explainWrong(q.options.indexOf('不变'));
    expect(t, contains('10 厘米移到 30 厘米'));
    expect(t, contains(q.why));
  });
}
