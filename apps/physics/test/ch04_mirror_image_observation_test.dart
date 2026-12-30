import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/mirror_try.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation_page.dart';
import 'package:lelexue_physics/ch04_mirror_image_series_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'support/settlement_expect.dart';

void main() {
  final data = parseMirrorData(
    File('assets/pep/g8a/data/ch04-observation-mirror-image.json')
        .readAsStringSync(),
  );

  test('像距等于物距由读数推出', () {
    expect(data.distances, [10, 15, 20]);
    expect(data.allEqual, isTrue);
    expect(const MirrorReading(10, 12, true, true).equalDistance, isFalse);
    expect(isImagePredictionCorrect(10, data.readingFor(10)), isTrue);
    expect(isImagePredictionCorrect(15, data.readingFor(10)), isFalse);
  });

  test('至少调 2 档才可对照', () {
    expect(canCompare({10}), isFalse);
    expect(canCompare({10, 20}), isTrue);
  });

  test('5 道小题，4 个互不相同选项，答案下标在范围内', () {
    expect(data.questions.length, 5);
    for (final q in data.questions) {
      expect(q.options.toSet().length, 4);
      expect(q.answer, inInclusiveRange(0, 3));
      expect(q.isCorrect(q.answer), isTrue);
      expect(q.isCorrect((q.answer + 1) % 4), isFalse);
    }
  });

  testWidgets('先预测、调 2 档后才能对照', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Ch04MirrorImageObservationPage(data: data)),
    );
    expect(find.byKey(const Key('mirror-set-10')), findsNothing);
    // 走查：预测前就要有图（平面镜和物体）。
    expect(find.byKey(const Key('mirror-diagram')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mirror-guess-10')));
    await tester.pump();
    expect(
      tester
          .widget<LxButton>(find.byKey(const Key('mirror-guess-15')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('mirror-set-10')));
    await tester.pump();
    expect(
      tester
          .widget<LxButton>(find.byKey(const Key('mirror-compare')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('mirror-set-20')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-compare')));
    await tester.pump();
    expect(find.textContaining('预测正确'), findsOneWidget);
    expect(find.textContaining('虚像'), findsOneWidget);
  });

  test('观测页文案来自数据，缺键解析即报错', () {
    expect(data.text('moveHint'), '移动蜡烛（至少试 2 档）：');
    expect(data.text('optionLabel', {'letter': 'A', 'cm': 10}), 'A：10 厘米');
    expect(mirrorConclusion(true, data), startsWith('预测正确。'));
    expect(mirrorConclusion(false, data), contains('想一想'));
    final src = File('assets/pep/g8a/data/ch04-observation-mirror-image.json')
        .readAsStringSync();
    final j = jsonDecode(src) as Map<String, dynamic>;
    (j['texts'] as Map<String, dynamic>).remove('concWrong');
    expect(() => parseMirrorData(jsonEncode(j)), throwsFormatException);
  });

  test('星级：预测与小题各 1★', () {
    expect(mirrorStars(true, 5, 5), 2);
    expect(mirrorStars(true, 3, 5), 1);
    expect(mirrorStars(false, 4, 5), 1);
    expect(mirrorStars(false, 2, 5), 0);
  });

  testWidgets('整关：预测对照后答 5 题全对得 2★', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final src = File('assets/pep/g8a/data/ch04-observation-mirror-image.json')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(home: Ch04MirrorImageSeriesPage(source: src)),
    );
    await tester.tap(find.byKey(const Key('mirror-guess-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-20')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-compare')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-series-start')));
    await tester.pump();
    for (final q in data.questions) {
      await mirrorAnswer(tester, q, q.answer);
      await tester.ensureVisible(find.byKey(const Key('mirror-series-next')));
    await tester.tap(find.byKey(const Key('mirror-series-next')));
      await tester.pump();
    }
    expect(find.text('小题答对 5 / 5'), findsOneWidget);
    expectSettlementShown();
  });
}
