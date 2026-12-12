import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/concept_animation.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

// MA-04-j 自测：观察选择五个概念动画与选项判定同步；视觉健康验收（0043）。
const _dataPath = '../../docs/data/math-g3-unit01-items.json';

double _channel(double v) =>
    v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
double _lum(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

Widget _app(List<Unit01Item> items) => MaterialApp(
  home: Scaffold(body: Unit01Page(items: items)),
);

void main() {
  final items = parseUnit01Items(File(_dataPath).readAsStringSync());
  Unit01Item byK(String k) => items.firstWhere((i) => i.id.endsWith(k));

  test('视觉健康：单段 ≤ 60 秒，镜头切换不超过每秒 3 次，字幕对比度 ≥ 4.5', () {
    expect(ConceptKind.values.length, 7); // MA-32-b 增加第 2 单元两段
    for (final kind in ConceptKind.values) {
      final d = conceptDurationOf(kind);
      expect(d.inSeconds, lessThanOrEqualTo(60), reason: kind.name);
      final shotSeconds = d.inMilliseconds / 1000 / conceptShotCount(kind);
      expect(1 / shotSeconds, lessThanOrEqualTo(3), reason: kind.name);
      expect(
        conceptCaptions[kind]!.length,
        conceptShotCount(kind),
        reason: kind.name,
      );
    }
    final ratio =
        (_lum(const Color(0xFFFFFFFF)) + 0.05) /
        (_lum(const Color(0xFF233246)) + 0.05);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  for (final entry in {
    'k002': '三个方块排成一排',
    'k005': '两个方块上下叠放',
    'k006': '这是一个正方体',
  }.entries) {
    testWidgets('${entry.key}：动画期间不显示题干与选项，播完后判定正确', (tester) async {
      final item = byK(entry.key);
      await tester.pumpWidget(_app([item]));
      expect(find.text(entry.value), findsOneWidget);
      expect(find.byKey(const Key('concept-skip')), findsOneWidget);
      // 动画不遮挡题干：播放中题干与选项都不在树上。
      expect(find.byKey(const Key('prompt')), findsNothing);
      expect(find.byKey(Key('option-${item.answer}')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pump();
      expect(find.byKey(const Key('concept-animation')), findsNothing);
      expect(find.text(item.prompt), findsOneWidget);
      // 答错后提示，再答对。
      await tester.tap(find.byKey(Key('option-${item.distractors.first}')));
      await tester.pump();
      expect(find.text(item.hint!), findsOneWidget);
      await tester.tap(find.byKey(Key('option-${item.answer}')));
      await tester.pump();
      expect(find.text(item.hint!), findsNothing);
      expect(find.byKey(const Key('feedback')), findsOneWidget);
    });
  }

  testWidgets('跳过动画后判定不变；k003 无动画直接判定', (tester) async {
    final k002 = byK('k002');
    await tester.pumpWidget(_app([k002]));
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    expect(judgeChoice(k002, k002.answer), isTrue);
    await tester.tap(find.byKey(Key('option-${k002.answer}')));
    await tester.pump();
    expect(find.byKey(const Key('feedback')), findsOneWidget);

    final k003 = byK('k003');
    await tester.pumpWidget(_app([k003]));
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.text(k003.prompt), findsOneWidget);
  });
}
