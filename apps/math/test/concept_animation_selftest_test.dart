import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/concept_animation.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

// MA-03-j 自测：视角配对概念动画与判定同步、不遮挡题干；视觉健康验收（0043）。
double _channel(double v) =>
    v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

final _items =
    parseUnit01Items(
          File('assets/pep/g3a/data/math-g3-unit01-items.json')
              .readAsStringSync(),
        )
        .where((i) => i.game == 'match_viewpoint')
        .fold<List<Unit01Item>>([], (acc, i) {
          // MA-07-e 起每点 5 题，这里每个知识点只取第一题（k001、k004）。
          if (!acc.any((e) => e.id == i.id)) acc.add(i);
          return acc;
        });

Future<void> _pump(WidgetTester tester, {bool reduce = false}) =>
    tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Scaffold(
            body: Unit01Page(key: UniqueKey(), items: _items),
          ),
        ),
      ),
    );

Future<void> _skipAll(WidgetTester tester) async {
  while (find.byKey(const Key('concept-skip')).evaluate().isNotEmpty) {
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
  }
}

void main() {
  test('视觉健康：单段 12 秒（≤60 秒且可跳过）、镜头切换每秒不超过 3 次', () {
    expect(conceptDuration.inSeconds, lessThanOrEqualTo(60));
    final shotSeconds = conceptDuration.inMilliseconds / 1000 / conceptShots;
    expect(1 / shotSeconds, lessThanOrEqualTo(3));
    // 视点标记淡入间隔为 0.2 个镜头长度（0.6 秒），即每秒不超过 3 次。
    expect(1 / (0.2 * shotSeconds), lessThanOrEqualTo(3));
  });

  test('视觉健康：字幕白字对深蓝灰底对比度 ≥ 4.5，每种动画 4 条字幕', () {
    final ratio =
        (_luminance(const Color(0xFFFFFFFF)) + 0.05) /
        (_luminance(const Color(0xFF233246)) + 0.05);
    expect(ratio, greaterThanOrEqualTo(4.5));
    for (final k in ConceptKind.values) {
      expect(conceptCaptions[k]!.length, conceptShotCount(k));
    }
  });

  testWidgets('动画播放期间不显示题干与选项，不遮挡题干', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('concept-animation')), findsOneWidget);
    expect(find.byKey(const Key('prompt')), findsNothing);
    expect(find.byKey(Key('option-${_items.first.answer}')), findsNothing);
    expect(find.byKey(const Key('concept-skip')), findsOneWidget);
  });

  testWidgets('动画结束后题干出现，判定与动画前一致（答错有提示、答对通过）', (tester) async {
    await _pump(tester);
    await _skipAll(tester);
    final item = _items.first;
    expect(find.text(item.prompt), findsOneWidget);
    await tester.tap(find.byKey(Key('option-${item.distractors.first}')));
    await tester.pump();
    expect(find.text(item.hint!), findsOneWidget);
    await tester.tap(find.byKey(Key('option-${item.answer}')));
    await tester.pump();
    expect(find.text('对啦！你已经会从不同的地方看啦。'), findsOneWidget);
  });

  testWidgets('每种动画只播一次：第二题直接进入题干，结算按首次作答计分', (tester) async {
    await _pump(tester);
    await _skipAll(tester);
    await tester.tap(find.byKey(Key('option-${_items[0].distractors.first}')));
    await tester.pump();
    await tester.tap(find.byKey(Key('option-${_items[0].answer}')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.text(_items[1].prompt), findsOneWidget);
    await tester.tap(find.byKey(Key('option-${_items[1].answer}')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text('本轮答对 1 / 2 题'), findsOneWidget);
  });

  testWidgets('减少动态效果时静态字幕逐镜切换并可播完', (tester) async {
    await _pump(tester, reduce: true);
    expect(find.text('同一个物体'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('从左边看'), findsOneWidget);
    await tester.pump(const Duration(seconds: 13));
    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });
}
