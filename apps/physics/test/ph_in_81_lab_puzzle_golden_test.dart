import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_lab_puzzle.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

// PH-IN-81 ②（决定 0094）：实验室解谜命中后切档位，状态重置、滑杆可拖；提高档按 0.9–1.1 判定。
void main() {
  testWidgets('实验室解谜 golden：命中后切到提高档，滑杆未锁、未命中不判对', (t) async {
    final src = File('assets/pep/g8a/data/ch01_lab_puzzle.json')
        .readAsStringSync();
    await t.binding.setSurfaceSize(const Size(500, 1100));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Ch01LabPuzzlePage(source: src),
      ),
    );
    t.widget<Slider>(find.byKey(const Key('puzzle-slope'))).onChanged!(1);
    await t.pump();
    t.widget<Slider>(find.byKey(const Key('puzzle-start'))).onChanged!(1);
    await t.pump();
    await t.tap(find.byKey(const Key('puzzle-run')));
    await t.pump();
    expect(find.byType(SettlementPanel), findsOneWidget);
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_lab_puzzle_solved.png'),
    );

    await t.tap(find.byKey(const Key('puzzle-tier-advanced')));
    await t.pump();
    expect(find.byType(SettlementPanel), findsNothing);
    expect(
      t.widget<Slider>(find.byKey(const Key('puzzle-slope'))).onChanged,
      isNotNull,
    );
    final v = puzzleSpeed(1, 1);
    expect(puzzleHit(PuzzleTier.advanced, 1, 1), v >= 0.9 && v <= 1.1);
    t.widget<Slider>(find.byKey(const Key('puzzle-slope'))).onChanged!(2);
    await t.pump();
    await t.tap(find.byKey(const Key('puzzle-run')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_lab_puzzle_advanced.png'),
    );
  });
}
