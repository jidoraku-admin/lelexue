import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_lens_image_observation.dart';
import 'package:lelexue_physics/ch05_workshop_telescope.dart';
import 'package:lelexue_physics/ch05_workshop_telescope_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';

void main() {
  final d = parseTelescopeData(
    File('assets/pep/g8a/data/ch05-workshop-telescope.json').readAsStringSync(),
  );

  bool judge(Map<String, String> pl) => judgeTelescope(d, pl).correct;

  test('判定：物镜焦距大于目镜才对，相同或颠倒不对', () {
    expect(judge({'objective': 'convex30', 'eyepiece': 'convex10'}), isTrue);
    expect(judge({'objective': 'convex30', 'eyepiece': 'convex15'}), isTrue);
    expect(judge({'objective': 'convex10', 'eyepiece': 'convex30'}), isFalse);
    expect(judge({'objective': 'convex15', 'eyepiece': 'convex15'}), isFalse);
    expect(judge({'objective': 'convex30'}), isFalse);
  });

  test('成像描述由数据文案拼出（PH-IN-24）', () {
    expect(d.describe(objectiveImage(d, 30)), '倒立、缩小、实像');
    expect(d.describe(computeLens(5, 10)), '正立、放大、虚像');
  });

  test('凹透镜与平面镜放入凸透镜槽位时弹回，不进入放置', () {
    final e = DragBuildEngine()..start(d.toConfig(onAnswer: (_) {}));
    expect(e.place('objective', 'concave'), isFalse);
    expect(e.place('eyepiece', 'plane'), isFalse);
    expect(e.placements, isEmpty);
    expect(e.place('objective', 'convex30'), isTrue);
    expect(e.place('eyepiece', 'convex10'), isTrue);
    expect(e.submit().completed, isTrue);
    e.dispose();
  });

  test('物镜成像由公式推出：远处物体成倒立缩小实像', () {
    for (final f in [30, 15, 5]) {
      final r = objectiveImage(d, f);
      expect(r.size, LensSize.smaller);
      expect(r.upright, isFalse);
      expect(predictionMatches(0, r), isTrue);
      expect(predictionMatches(1, r), isFalse);
      expect(predictionMatches(2, r), isFalse);
    }
  });

  test('间距档位：等于焦距之和最清晰，只比较区间', () {
    expect(gapQuality(0), GapQuality.clear);
    expect(gapQuality(-5), GapQuality.slightlyBlurred);
    expect(gapQuality(10), GapQuality.blurred);
    expect(gapCm(30, 5, 0), 35);
    expect(d.gapOffsets.length, 5);
  });

  test('星级：第 1–2 次且预测对 3★，第 3–4 次或预测错 2★，其余 1★', () {
    expect(telescopeStars(attempt: 1, predictionOk: true), 3);
    expect(telescopeStars(attempt: 2, predictionOk: true), 3);
    expect(telescopeStars(attempt: 2, predictionOk: false), 2);
    expect(telescopeStars(attempt: 4, predictionOk: true), 2);
    expect(telescopeStars(attempt: 5, predictionOk: true), 1);
  });

  testWidgets('页面：显示搭建界面与安全提示', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    await tester.pumpWidget(
      MaterialApp(home: Ch05WorkshopTelescopePage(data: d)),
    );
    expect(find.textContaining('制作望远镜'), findsWidgets);
    expect(find.textContaining('不要用望远镜直接看太阳'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });

  test('页面文案来自数据：占位符全部代入，缺键即报错', () {
    for (final k in telescopeTextKeys) {
      final t = d.text(k, {
        'object': 'X',
        'distance': 1,
        'focal': 2,
        'result': 'Y',
        'title': 'T',
        'gap': 3,
        'quality': 'Q',
        'stars': 3,
        'attempt': 1,
        'predict': 'P',
      });
      expect(t, isNotEmpty);
      expect(t.contains('{'), isFalse, reason: k);
    }
    final src = File(
      'assets/pep/g8a/data/ch05-workshop-telescope.json',
    ).readAsStringSync().replaceAll('"gapBest"', '"gapBestX"');
    expect(() => parseTelescopeData(src), throwsFormatException);
  });
}
