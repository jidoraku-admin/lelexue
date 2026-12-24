import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/read_along_score_page.dart';
import 'package:material_ui/material_ui.dart';

/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('整句跟读：没有本机评分时退回自评，不报错', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: ReadAlongScorePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final self = find.byKey(const Key('ras-self'));
    for (var i = 0; i < 40 && self.evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(self, findsOneWidget);
    expect(
      find.byKey(const Key('ras-hint'), skipOffstage: false),
      findsOneWidget,
    );
    await t.tap(self);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('ras-sentence')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
