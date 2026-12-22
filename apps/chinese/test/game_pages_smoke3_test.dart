// CH-90 第三批：配对消除（字音、找字）与听写页的冒烟测试（390、1280 宽）：能打开、不空白，听写能玩到完成页。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/dictation_page.dart';
import 'package:lelexue_chinese/ui/pair_eliminate_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

ChineseUnitData _unit() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

const _sizes = <String, Size>{'390': Size(390, 844), '1280': Size(1280, 800)};

void _expectNotBlank(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .where(
        (t) => (t.data ?? t.textSpan?.toPlainText() ?? '').trim().isNotEmpty,
      );
  expect(texts, isNotEmpty, reason: '整屏没有任何文字');
  final taps = find.byWidgetPredicate(
    (w) => w is InkWell || w is GestureDetector || w is Draggable,
  );
  expect(taps, findsWidgets, reason: '没有任何可操作控件');
}

CharCard _c(String ch, String word) => CharCard(
  char: ch,
  pinyin: 'p',
  radical: 'r',
  radicalName: '',
  strokeCount: 3,
  structure: '左右',
  meaning: 'm',
  words: [word],
);

Widget _dictation() => DictationPage(cards: [_c('清', '清水'), _c('晴', '晴天')]);

void main() {
  final pages = <String, Widget Function()>{
    '配对消除（字音）': () => PairEliminatePage(
      mode: PairMode.pinyin,
      matchConfig: buildMatchConfig(_unit(), (_) {}),
    ),
    '配对消除（找字）': () {
      final u = _unit();
      return PairEliminatePage(
        mode: PairMode.radical,
        fallingConfig: buildFallingConfig(u, (_) {}),
        question: u.fallingQuestion,
      );
    },
    '听写': _dictation,
  };
  for (final p in pages.entries) {
    for (final e in _sizes.entries) {
      testWidgets('${p.key} @${e.key} 能打开且不空白', (tester) async {
        tester.view.physicalSize = e.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(home: p.value()));
        await tester.pump();
        _expectNotBlank(tester);
      });
    }
  }

  for (final e in _sizes.entries) {
    testWidgets('听写 @${e.key} 玩到完成页', (tester) async {
      tester.view.physicalSize = e.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: _dictation()));
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(const ValueKey('dictation-to-write')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('dictation-written')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('dictation-right')));
        await tester.pump();
      }
      expect(find.byKey(const ValueKey('dictation-done')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
