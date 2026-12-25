import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/recognize_from_unit.dart';
import 'package:lelexue_english/ui/recognize_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// EN-T-392：⑧看图选词结算页 golden（决定 0094）——玩到统一结算页后截图，
/// 图里有乐乐、星级、学到内容、再来一组/回到课。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('看图选词：玩到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    // 固定随机种子：题序与选项顺序固定，golden 才稳定。
    final unit = await tester.runAsync(
      () => const UnitRepository().load('assets/data/pep/unit1.json'),
    );
    final questions = recognizeQuestionsFromWords(
      unit!.words,
      random: Random(7),
    );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: RecognizePage(questions: questions)),
      ),
    );
    final option = find.byKey(const Key('rec-option-0'));
    for (var i = 0; i < 40 && option.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(option, findsOneWidget, reason: '整屏空白：没有选项');
    final done = find.byKey(const Key('rec-done'));
    for (var n = 0; n < 200 && done.evaluate().isEmpty; n++) {
      if (option.evaluate().isNotEmpty) {
        await tester.tap(option);
      }
      await tester.pump(const Duration(milliseconds: 1500));
      expect(tester.takeException(), isNull);
    }
    expect(done, findsOneWidget, reason: '没有到结算页');
    expect(find.byType(SettlementPanel), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/recognize_result.png'),
    );
  });
}
