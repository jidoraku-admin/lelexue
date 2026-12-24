// MA-98：条块、角卡、分块三页的确认按钮文字非空、字色与底色对比度足够。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/build/build_button_theme.dart';
import 'package:lelexue_math/build/fraction_judge.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxTheme;

String _read(String name) =>
    File('assets/pep/g3a/data/$name').readAsStringSync();

Future<void> _check(WidgetTester t, Widget page) async {
  t.view.physicalSize = const Size(390, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: LxTheme.theme(),
      home: Scaffold(body: page),
    ),
  );
  final button = find.byType(FilledButton);
  expect(button, findsOneWidget);
  final text = find.descendant(of: button, matching: find.byType(Text));
  expect(text, findsOneWidget);
  final label = (t.widget<Text>(text).data ?? '').trim();
  expect(label, isNotEmpty);

  final style = Theme.of(t.element(button)).filledButtonTheme.style!;
  final fg = style.foregroundColor!.resolve({})!;
  final bg = style.backgroundColor!.resolve({})!;
  expect(fg, isNot(bg));
  expect(buildButtonContrast(fg, bg), greaterThanOrEqualTo(4.5));
  final dyn = DefaultTextStyle.of(t.element(text)).style;
  expect(dyn.color, isNotNull);
  expect(buildButtonContrast(dyn.color!, bg), greaterThanOrEqualTo(4.5));
  // 重玩 12-25：按钮字体族丢失会渲染成豆腐块（空胶囊），清空/撤回/检查都必须带共通中文字体。
  expect(dyn.fontFamily, LxTheme.fontFamily);
  for (final tb in find.byType(TextButton).evaluate()) {
    final tt = find.descendant(
      of: find.byWidget(tb.widget),
      matching: find.byType(Text),
    );
    expect(
      DefaultTextStyle.of(t.element(tt.first)).style.fontFamily,
      LxTheme.fontFamily,
    );
  }

  // 禁用态（答完后）也要看得清字：字色与禁用底色对比度足够。
  final dfg = style.foregroundColor!.resolve({WidgetState.disabled})!;
  final dbg = style.backgroundColor!.resolve({WidgetState.disabled})!;
  expect(buildButtonContrast(dfg, dbg), greaterThanOrEqualTo(4.5));
}

void main() {
  testWidgets('角卡拼搭：检查按钮有字且对比度够', (t) async {
    final items = parseAngleItems(_read('math-g3-unit05-build-items.json'));
    await _check(
      t,
      AnglePracticePage(items: [items.first], tracker: MasteryTracker()),
    );
  });

  testWidgets('条块搭长度：检查按钮有字且对比度够', (t) async {
    final items = parseLengthItems(_read('math-g3-unit03-build-items.json'));
    await _check(t, LengthPracticePage(items: [items.first]));
  });

  testWidgets('分块拼分数：检查按钮有字且对比度够', (t) async {
    final items = parseFractionItems(_read('math-g3-unit06-build-items.json'));
    await _check(t, FractionPracticePage(items: [items.first]));
  });
}
