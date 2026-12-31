import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/cover_word_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-604：遮词自测玩到结算——390、1280 宽，遮中文、遮英文两面，
/// 每题按词表挑出正确选项，6 个词后进入结算页，不抛异常、不溢出。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  testWidgets('遮词自测：390、1280 宽两面都能玩到结算', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    final words = <String, String>{}; // en -> zh
    for (final w
        in (jsonDecode(
              File('assets/data/pep/unit1.json').readAsStringSync(),
            )['words']
            as List)) {
      words['${w['en']}'] = '${w['zh']}';
    }
    final zhToEn = {for (final e in words.entries) e.value: e.key};
    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const CoverWordPage(assetPath: 'assets/data/pep/unit1.json'),
        ),
      );
      final card = find.byKey(const Key('cover-card'));
      for (var i = 0; i < 40 && card.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(card, findsOneWidget, reason: '$width 整屏空白：没有词牌');

      for (final side in ['cover-zh', 'cover-en']) {
        await tester.tap(find.byKey(Key(side)));
        await tester.pump();
        final coverZh = side == 'cover-zh';
        final result = find.byKey(const Key('cover-result'));
        for (var n = 0; n < 10 && result.evaluate().isEmpty; n++) {
          final shown = tester
              .widget<Text>(find.byKey(const Key('cover-shown')))
              .data!;
          final answer = coverZh ? words[shown]! : zhToEn[shown]!;
          if (!coverZh) {
            // 遮英文是拼写版：按字母逐个点字母牌。
            final used = <int>{};
            for (final ch in answer.split('')) {
              for (var k = 0; k < 12; k++) {
                final t = find.byKey(Key('cover-tile-$k'));
                if (t.evaluate().isEmpty) break;
                if (used.contains(k)) continue;
                if (find
                    .descendant(of: t, matching: find.text(ch))
                    .evaluate()
                    .isNotEmpty) {
                  used.add(k);
                  await tester.ensureVisible(t);
                  await tester.tap(t);
                  await tester.pump();
                  break;
                }
              }
            }
          }
          for (var i = 0; i < (coverZh ? 3 : 0); i++) {
            // 选项可能是图（没有文字），就逐个点，选对或错满两次都会出「下一个」。
            final b = find.byKey(Key('cover-opt-$i'));
            if (find.byKey(const Key('cover-next')).evaluate().isNotEmpty) {
              break;
            }
            await tester.ensureVisible(b);
            await tester.tap(b);
            await tester.pump();
          }
          final next = find.byKey(const Key('cover-next'));
          expect(next, findsOneWidget, reason: '$width $side 选对没有下一步');
          await tester.ensureVisible(next);
          await tester.tap(next);
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull, reason: '$width $side');
        }
        expect(result, findsOneWidget, reason: '$width $side 没到结算');
        expect(find.text('这一局学到了什么'), findsOneWidget);
        await tester.tap(find.textContaining('一组'));
        await tester.pump();
      }
    }
  });
}
