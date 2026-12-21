import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/dictation_page.dart';
import 'package:lelexue_chinese/ui/stroke_compare_view.dart';
import 'package:material_ui/material_ui.dart';

CharCard _card(String ch, {int n = 2}) => CharCard(
  char: ch,
  pinyin: 'p',
  radical: 'r',
  radicalName: '',
  strokeCount: n,
  structure: '左右',
  meaning: 'm',
  words: [ch + ch],
  strokes: [
    for (var i = 0; i < n; i++)
      [
        [100.0, 700.0 - i * 100],
        [500.0, 700.0 - i * 100],
      ],
  ],
);

void main() {
  testWidgets('看笔顺：点击播放、可重播、播放中销毁不报错', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StrokeCompareView(card: _card('清'))),
      ),
    );
    expect(find.byKey(const ValueKey('stroke-compare-canvas')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('stroke-compare-play')));
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('stroke-compare-play'))); // 重播
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpWidget(const SizedBox());
    expect(t.takeException(), isNull);
  });

  testWidgets('无笔顺数据时不显示、不报错', (t) async {
    final c = CharCard(
      char: '晴',
      pinyin: 'p',
      radical: 'r',
      radicalName: '',
      strokeCount: 3,
      structure: '左右',
      meaning: 'm',
      words: const ['晴天'],
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StrokeCompareView(card: c)),
      ),
    );
    expect(find.byKey(const ValueKey('stroke-compare')), findsNothing);
  });

  // 数据驱动：换两组字都通过；播放不影响自评与完成判定。
  for (final chars in [
    ['清', '晴'],
    ['扬', '桥', '田'],
  ]) {
    testWidgets('听写页对照笔顺后自评完成：$chars', (t) async {
      Set<String>? reported;
      await t.pumpWidget(
        MaterialApp(
          home: DictationPage(
            cards: [for (final c in chars) _card(c)],
            onFinished: (s) => reported = s,
          ),
        ),
      );
      for (var i = 0; i < chars.length; i++) {
        await t.tap(find.byKey(const ValueKey('dictation-to-write')));
        await t.pump();
        await t.tap(find.byKey(const ValueKey('dictation-written')));
        await t.pump();
        expect(find.byKey(const ValueKey('stroke-compare')), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('stroke-compare-play')));
        await t.pump(const Duration(milliseconds: 400));
        await t.ensureVisible(find.byKey(const ValueKey('dictation-right')));
        await t.pump();
        await t.tap(find.byKey(const ValueKey('dictation-right')));
        await t.pump();
      }
      expect(find.byKey(const ValueKey('dictation-done')), findsOneWidget);
      expect(reported, isEmpty);
    });
  }
}
