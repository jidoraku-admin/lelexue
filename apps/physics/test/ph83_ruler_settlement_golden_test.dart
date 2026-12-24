import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/audio/audio_sfx_player.dart';
import 'package:lelexue_physics/main.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';
import 'support/settlement_expect.dart';

// PH-IN-83（决定 0094 补充）：刻度尺观察页（第一章第一关）玩到结算页的 golden 图。
// 图证明：结算页上有乐乐、星级、下一步按钮。
const double _pxPerCm = 73.6;

void main() {
  testWidgets('刻度尺观察页：玩到结算页（golden）', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 测试环境没有音频插件：关掉音效，只验证画面。
    AudioSfxPlayer.enabled = false;
    addTearDown(() => AudioSfxPlayer.enabled = true);
    // 真实 App 里该页由课程页 push 进入，所以有「下一步」；测试同样从上一页进入。
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) => FirstSlicePage(
                  questions: ch01.p1,
                  knowledgePointId: ch01.p1KnowledgePointId,
                  texts: ch01.p1Texts,
                ),
              ),
            ),
            child: const Text('进入'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('进入'));
    await tester.pumpAndSettle();
    final ruler = find
        .descendant(
          of: find.byType(GestureDetector),
          matching: find.byType(CustomPaint),
        )
        .first;
    for (final q in firstSliceQuestions.whereType<RulerQuestion>()) {
      final topLeft = tester.getTopLeft(ruler);
      await tester.tapAt(topLeft + Offset(q.startCm * _pxPerCm, 45));
      await tester.pump();
      await tester.tapAt(topLeft + Offset(q.endCm * _pxPerCm, 45));
      await tester.pump();
      await tester.ensureVisible(find.text('确认'));
      await tester.tap(find.text('确认'));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expectSettlementShown();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph83_ruler_settlement.png'),
    );
  });
}
