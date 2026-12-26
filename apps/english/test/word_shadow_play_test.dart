import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-463：词卡拖拼——整词亮相 → 打散 → 拖进影子吸附 → 拼完看图与例句 → 自动下一个 → 结算。
/// 决定 0094 验收口径：会拖会点到结算页，并截 golden（亮相、拖动中、拼完三屏、结算）。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('词卡拖拼：亮相、拖动吸附、拼完图与例句、自动下一个、结算', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: WordDragPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final area = find.byKey(const ValueKey('word-drag-build-area'));
    for (var i = 0; i < 40 && area.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    // ① 整词亮相：先看到整个词，托盘里还没有打散的字母。
    expect(find.byKey(const ValueKey('word-drag-reveal')), findsOneWidget);
    expect(find.byKey(const ValueKey('en-drag-tray')), findsOneWidget);
    expect(find.byKey(const ValueKey('part-p0')), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/word_shadow_reveal.png'),
    );
    final areaY = tester.getTopLeft(area).dy;

    String partLetter(int k) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(ValueKey('part-p$k')),
            matching: find.byType(Text),
          ),
        )
        .data!;
    // ② 亮相结束后打散，字槽是空的（不再显示淡色答案字母），字槽位置不动。
    await tester.pump(const Duration(milliseconds: 2600));
    expect(find.byKey(const ValueKey('word-drag-reveal')), findsNothing);
    expect(find.byKey(const ValueKey('slot-box-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('shadow-s0')), findsNothing);
    expect(tester.getTopLeft(area).dy, areaY);
    expect(find.byKey(const ValueKey('part-p0')), findsOneWidget);

    final n = tester
        .widgetList(
          find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('slot-box-'),
          ),
        )
        .length;
    expect(n, greaterThan(1));
    final first = partLetter(0);

    // ③ 拖动中：按住的字母长出眼睛和嘴（有 CustomPaint），松手在第 1 格上吸附。
    final from = tester.getCenter(find.byKey(const ValueKey('part-p0')));
    final to = tester.getCenter(find.byKey(const ValueKey('slot-box-0')));
    final g = await tester.startGesture(from);
    await g.moveTo(to + const Offset(6, 4));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/word_shadow_dragging.png'),
    );
    await g.up();
    await tester.pump();
    expect(find.byKey(const ValueKey('slot-s0')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('slot-s0'))).data,
      first,
    );

    // ④ 其余字母点选入格，拼完后出现词图和例句，字母变色。
    for (var k = 1; k < n; k++) {
      await tester.tap(find.byKey(ValueKey('part-p$k')));
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('word-drag-next')), findsOneWidget);
    expect(find.text('搭建完成！'), findsNothing);
    final ex = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('word-drag-example')),
        matching: find.byType(Text),
      ),
    );
    expect(ex.data, isNotEmpty, reason: '拼完没有例句');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/word_shadow_done.png'),
    );

    // ⑤ 朗读后自动进入下一个词（不点下一个按钮）。
    await tester.pump(const Duration(milliseconds: 3600));
    expect(find.byKey(const ValueKey('word-drag-reveal')), findsOneWidget);

    // ⑥ 后面的词全部拼完走到结算页。
    final result = find.byKey(const ValueKey('word-drag-result'));
    var guard = 0;
    while (result.evaluate().isEmpty && guard++ < 40) {
      await tester.pump(const Duration(milliseconds: 2600));
      final m = find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('slot-box-'),
          )
          .evaluate()
          .length;
      if (m > 0) {
        for (var k = 0; k < m; k++) {
          await tester.tap(find.byKey(ValueKey('part-p$k')));
          await tester.pump();
        }
      }
      await tester.pump(const Duration(milliseconds: 3600));
      expect(tester.takeException(), isNull);
    }
    expect(result, findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/word_shadow_result.png'),
    );
  });
}
