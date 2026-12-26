import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_lab_puzzle.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'support/settlement_expect.dart';

// PH-IN-18：第一章「实验室解谜」样板。
void main() {
  final src = File('assets/pep/g8a/data/ch01_lab_puzzle.json')
      .readAsStringSync();

  test('文案数据：键齐全，缺键报错', () {
    final d = parsePuzzleData(src);
    for (final k in puzzleTextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    expect(() => parsePuzzleData('{"texts":{}}'), throwsFormatException);
  });

  test('速度公式与命中判定', () {
    expect(puzzleSpeed(1, 1), closeTo(2 / puzzleTime(1, 1), 1e-9));
    expect(puzzleHit(PuzzleTier.basic, 1, 1), isTrue);
    expect(puzzleHit(PuzzleTier.basic, 0, 0), isFalse);
  });

  test('提高档连错两次降为标准，其他档不变', () {
    expect(tierAfterMisses(PuzzleTier.advanced, 1), PuzzleTier.advanced);
    expect(tierAfterMisses(PuzzleTier.advanced, 2), PuzzleTier.standard);
    expect(tierAfterMisses(PuzzleTier.basic, 5), PuzzleTier.basic);
  });

  testWidgets('没命中给提示，命中后显示「你刚才用到的道理」', (t) async {
    var solved = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Ch01LabPuzzlePage(source: src, onSolved: () => solved++),
      ),
    );
    expect(find.byKey(const Key('puzzle-hint')), findsOneWidget);
    await t.tap(find.byKey(const Key('puzzle-run')));
    await t.pump();
    expect(find.byKey(const Key('puzzle-tip')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsNothing);
    t.widget<Slider>(find.byKey(const Key('puzzle-slope'))).onChanged!(1);
    await t.pump();
    t.widget<Slider>(find.byKey(const Key('puzzle-start'))).onChanged!(1);
    await t.pump();
    await t.tap(find.byKey(const Key('puzzle-run')));
    await t.pump();
    expectSettlementShown();
    expect(solved, 1);
    expect(find.text('回到课'), findsOneWidget);
  });

  testWidgets('页头高亮「闯」（phase 2）', (t) async {
    await t.pumpWidget(
      MaterialApp(home: Ch01LabPuzzlePage(source: src, onSolved: () {})),
    );
    expect(t.widget<LessonScaffold>(find.byType(LessonScaffold)).phase, 2);
  });
}
