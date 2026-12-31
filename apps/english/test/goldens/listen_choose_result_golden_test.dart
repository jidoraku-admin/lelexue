import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/listen_choose_question.dart';
import 'package:lelexue_english/ui/listen_choose_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// EN-T-392 ⑧：听选结算页 golden（决定 0094）——390 宽答完全部题后截图，并点「再听一组」回到第 1 题。
void main() {
  testWidgets('听选：答到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    final qs = parseListenChooseBank(
      File('assets/data/pep/question_bank/unit1_listen_choose.json')
          .readAsStringSync(),
    ).take(3).toList();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenChoosePage(questions: qs, onSpeak: (k, r) {}),
        ),
      ),
    );
    for (final q in qs) {
      await tester.tap(find.byKey(Key('lc-option-${q.answerIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('lcp-next')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const Key('lcp-done')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/listen_choose_result.png'),
    );
    await tester.tap(find.textContaining('一组'));
    await tester.pump();
    expect(find.text('第 1 / 3 题'), findsOneWidget);
  });
}
