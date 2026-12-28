// C-IN-74：搭建两页（装配、试运行）的确认按钮文字非空、字色与底色对比度足够。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_button_theme.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_page.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_run_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart' show LxTheme;

Future<void> _check(WidgetTester t, Widget page, String expectedLabel) async {
  t.view.physicalSize = const Size(390, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: LxTheme.theme(), home: page));
  // C-IN-81：B2-1 现有安全提示页，先点「我读完了」。
  await t.tap(find.text('我读完了'));
  await t.pump();
  final button = find.byType(FilledButton);
  expect(button, findsOneWidget);
  final text = find.descendant(of: button, matching: find.byType(Text));
  expect(text, findsOneWidget);
  final label = (t.widget<Text>(text).data ?? '').trim();
  expect(label, isNotEmpty);
  expect(label, expectedLabel);

  final style = Theme.of(t.element(button)).filledButtonTheme.style!;
  final fg = style.foregroundColor!.resolve({})!;
  final bg = style.backgroundColor!.resolve({})!;
  expect(fg, isNot(bg));
  expect(buildButtonContrast(fg, bg), greaterThanOrEqualTo(4.5));
  // C-IN-199：按钮 textStyle 会整体替换主题字体，必须显式带打包字体，
  // 否则网页端字形回退到 fonts.gstatic.com 的 Noto Sans 切片。
  final theme = Theme.of(t.element(button));
  expect(style.textStyle!.resolve({})!.fontFamily, LxTheme.fontFamily);
  expect(
    theme.textButtonTheme.style!.textStyle!.resolve({})!.fontFamily,
    LxTheme.fontFamily,
  );
}

void main() {
  final q = parseBuildQuestions(
    File('assets/rj/g9a/data/chemistry_unit2_build.json').readAsStringSync(),
  ).firstWhere((b) => buildRunKey(b) == 'B2-1');
  final run = parseBuildRunSpecs(
    File('assets/rj/g9a/data/chemistry_build_run.json').readAsStringSync(),
  )['B2-1']!;

  testWidgets('试运行页：按钮有字且对比度够', (t) async {
    await _check(
      t,
      BuildRunPage(
        scoring: ChemistryScoring(userId: UserId('u')),
        question: q,
        run: run,
      ),
      '试运行',
    );
  });

  testWidgets('装配页：提交按钮有字且对比度够', (t) async {
    await _check(
      t,
      BuildPage(
        scoring: ChemistryScoring(userId: UserId('u')),
        question: q,
      ),
      '检查',
    );
  });
}
