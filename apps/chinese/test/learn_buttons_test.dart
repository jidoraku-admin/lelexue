import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

/// CH-137 重开修补：学习页底部「上一屏／跳到要点／下一屏」不再是空胶囊，
/// 文字与底色显式配色（共通 GameSubmitButton）。
void main() {
  testWidgets('学习页底部按钮显示文字且有显式前景色', (t) async {
    final unit = UnitLearn.fromJson(
      jsonDecode(
        File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    await t.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(lesson: unit.forLesson(1)!, onComplete: () {}),
      ),
    );
    final skipText = find.descendant(
      of: find.byKey(const ValueKey('learn-skip')),
      matching: find.text('跳到要点'),
    );
    expect(skipText, findsOneWidget);
    for (final k in ['learn-prev', 'learn-next']) {
      final b = find.byKey(ValueKey(k));
      expect(b, findsOneWidget);
      expect(
        find.descendant(of: b, matching: find.byType(Text)),
        findsOneWidget,
        reason: '$k 没有文字',
      );
      final style = t
          .widget<FilledButton>(
            find.descendant(of: b, matching: find.byType(FilledButton)),
          )
          .style!;
      // 下一屏是唯一主按钮（白字）；上一屏是次要样式（白底深字）。
      expect(
        style.foregroundColor!.resolve({}),
        k == 'learn-next' ? Colors.white : isNot(Colors.white),
      );
    }
    expect(find.text('跳到要点'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('learn-next')));
    await t.pump();
    expect(find.byKey(const ValueKey('learn-screen-1')), findsOneWidget);
  });
}
