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
    // 没有设备识别时，跟读后要选「刚才听到的是哪一句」，不是点一下就过。
    expect(find.byKey(const Key('ras-sentence')), findsOneWidget);
    expect(find.text('听一听，再大声跟着读一遍'), findsOneWidget);
    await t.tap(self);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('ras-pick-title')), findsOneWidget);
    final opts = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey &&
          '${(w.key as ValueKey).value}'.startsWith('ras-opt-'),
    );
    expect(opts, findsNWidgets(3));
    // 最多选错一次，第二次一定能进入下一句（选对，或错两次先记住往下）。
    await t.tap(opts.first);
    await t.pump(const Duration(milliseconds: 300));
    if (find.byKey(const Key('ras-pick-title')).evaluate().isNotEmpty) {
      await t.tap(opts.at(1));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const Key('ras-pick-title')), findsNothing);
    expect(find.byKey(const Key('ras-self')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
