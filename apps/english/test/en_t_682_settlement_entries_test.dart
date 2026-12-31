import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/english_settlement.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-682：各玩法入口共用的结算页都有乐乐、星级、下一步、回到课、再来一组，
/// 且各入口页面确实走统一结算（上报由结算页出现时统一补传，见 progress_sync_settlement_test）。
void main() {
  testWidgets('统一结算页：乐乐、星级、下一步/回到课/再玩一组各自回调', (tester) async {
    var next = 0;
    var back = 0;
    var replay = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: EnglishSettlement(
          firstTryCorrect: 4,
          total: 5,
          learned: const [],
          onReplay: () => replay++,
          onBack: () => back++,
          onNext: () => next++,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    await tester.tap(find.text('下一步'));
    await tester.tap(find.text('回到课'));
    await tester.tap(find.text('再玩一组'));
    expect([next, back, replay], [1, 1, 1]);
  });

  test('点词成句、交叉填字、机关门、词卡拖拼等入口都走统一结算页', () {
    const entries = [
      'sentence_tap_page',
      'crossword_page',
      'gate_page',
      'word_drag_page',
      'fragment_word_page',
      'match_game_page',
      'sort_box_page',
      'spell_spot_page',
      'choose_page',
      'dictation_page',
    ];
    for (final e in entries) {
      final src = File('lib/ui/$e.dart').readAsStringSync();
      expect(src.contains('EnglishSettlement('), isTrue, reason: e);
    }
  });
}
