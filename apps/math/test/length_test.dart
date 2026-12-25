// MA-13 B4：条块搭长度判定、数据与练习页（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _any = LengthItem(
  id: 't1',
  knowledgePointId: 'math.g3.v1.u03.k001',
  prompt: 'p',
  targetMm: 35,
  allowedUnits: ['mm', 'cm', 'dm'],
);
const _cmOnly = LengthItem(
  id: 't2',
  knowledgePointId: 'math.g3.v1.u03.k002',
  prompt: 'p',
  targetMm: 100,
  allowedUnits: ['cm'],
);

void main() {
  test('反馈文案：长了、短了、空盘、用错条，不含数字答案', () {
    expect(lengthFeedback(_any, ['dm']), contains('长了'));
    expect(lengthFeedback(_any, ['cm']), contains('短了'));
    expect(lengthFeedback(_any, []), contains('先放'));
    expect(lengthFeedback(_cmOnly, ['dm']), contains('不能'));
  });

  test('比例尺：条块宽度按 1:10:100，目标长度能放进一屏宽', () {
    final s = lengthScale(_any, 300);
    expect(s * 35 * 1.3 <= 300 + 0.01, isTrue);
    expect(lengthScale(_cmOnly, 300) * 100 <= 300 + 0.01, isTrue);
  });

  test('MA-107②：全部题共用比例尺，同单位条块各题同宽，且每题放得下', () {
    final items = parseLengthItems(
      File('assets/pep/g3a/data/math-g3-unit03-build-items.json')
          .readAsStringSync(),
    );
    final s = lengthScaleForAll(items, 300);
    for (final it in items) {
      expect(s <= lengthScale(it, 300) + 1e-9, isTrue, reason: it.id);
    }
    expect(lengthScaleForAll([_any, _cmOnly], 300),
        lengthScaleForAll([_cmOnly, _any], 300));
    expect(lengthScaleForAll([_any], 300), lengthScale(_any, 300));
  });

  testWidgets('练习页：渲染题干，记录第一次作答', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseLengthItems(
      File('assets/pep/g3a/data/math-g3-unit03-build-items.json')
          .readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LengthPracticePage(
            items: [items.first],
            tracker: MasteryTracker(),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('length-prompt')), findsOneWidget);
    expect(find.byKey(const Key('length-progress')), findsOneWidget);
  });

  testWidgets('练习页：点托盘加条块、点拼板撤回，拼对后出现下一题', (t) async {
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LengthPracticePage(
            items: const [_cmOnly],
            tracker: MasteryTracker(),
          ),
        ),
      ),
    );
    Future<void> tap(String k) async {
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await t.pump();
    }

    for (var i = 0; i < 11; i++) {
      await tap('length-add-cm');
    }
    expect(find.byKey(const Key('length-placed-9')), findsOneWidget);
    expect(find.byKey(const Key('length-placed-10')), findsNothing); // 最多 10 根
    await tap('length-placed-9');
    await tap('length-check');
    expect(find.byKey(const Key('length-feedback')), findsOneWidget);
    expect(find.byKey(const Key('length-next')), findsNothing);
    await tap('length-add-cm');
    await tap('length-check');
    expect(find.byKey(const Key('length-next')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
