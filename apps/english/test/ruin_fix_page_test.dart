import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/ruin_fix_round.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:lelexue_english/ui/ruin_fix_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-622：遗迹修复六个单元 × 390/1280 宽都能玩完整局到结算；放错只提示不亮答案。
void main() {
  setUp(() => SpeechPlayer.enabled = false);
  final src = File('assets/data/pep/ruin_fix.json').readAsStringSync();
  final data = jsonDecode(src) as Map<String, dynamic>;

  testWidgets('游戏大厅可进入遗迹修复', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('遗迹修复'), 200);
    await tester.ensureVisible(find.text('遗迹修复'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('遗迹修复'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RuinFixPage), findsOneWidget);
    expect(find.byKey(const Key('ruin-progress')), findsOneWidget);
  });

  testWidgets('放错只提示、不亮答案，放对补上缺口', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: RuinFixPage(
          assetPath: 'assets/data/pep/unit1.json',
          dataSource: src,
          seed: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ruin-progress')), findsOneWidget);
    await tester.tap(find.byKey(const Key("ruin-cand-Bye!")));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ruin-note')), findsOneWidget);
    expect(find.textContaining('不合适'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('ruin-line-2')),
        matching: find.textContaining('缺了一句'),
      ),
      findsOneWidget,
      reason: '放错不能亮出答案',
    );
    await tester.tap(find.byKey(const Key("ruin-cand-I'm Mike.")));
    await tester.pumpAndSettle();
    expect(find.textContaining('修好了'), findsOneWidget);
    expect(find.byKey(const Key('ruin-next')), findsOneWidget);
  });

  testWidgets('六个单元都能玩到结算', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 1200);
      for (var u = 1; u <= 6; u++) {
        final slabs = ruinSlabsFromJson(data, 'unit$u');
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('$width-$u'),
            home: RuinFixPage(
              assetPath: 'assets/data/pep/unit$u.json',
              dataSource: src,
              seed: u,
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final s in slabs) {
          for (final g in s.gaps) {
            await tester.tap(find.byKey(Key('ruin-line-$g')));
            await tester.pump();
            final c = find.byKey(Key('ruin-cand-${s.lines[g]}'));
            await tester.ensureVisible(c);
            await tester.tap(c);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'U$u');
          }
          final next = find.byKey(const Key('ruin-next'));
          await tester.ensureVisible(next);
          await tester.tap(next);
          await tester.pumpAndSettle();
        }
        expect(
          find.byKey(const Key('ruin-result')),
          findsOneWidget,
          reason: 'U$u $width 没有到结算',
        );
      }
    }
  });
}
