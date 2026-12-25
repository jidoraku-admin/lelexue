import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

/// CH-160：第一单元「学」页每屏有配图或演示、有喇叭；纯文字屏数为 0。
UnitLearn _learn() => UnitLearn.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('2~8 单元每屏也有 visual 与喇叭内容（CH-160 第⑤条）', () {
    for (var u = 2; u <= 8; u++) {
      final unit = UnitLearn.fromJson(
        jsonDecode(
          File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync(),
        ) as Map<String, dynamic>,
      );
      for (final l in unit.lessons) {
        for (final s in l.screens) {
          expect(s.visual, isNotNull, reason: 'unit$u');
          expect(s.speak, isNotEmpty, reason: 'unit$u');
          if (s.visual!.kind == 'tap') expect(s.visual!.items, isNotEmpty);
        }
      }
    }
  });

  test('第一单元每屏 visual 非空，纯文字屏数为 0', () {
    var plain = 0;
    for (final l in _learn().lessons) {
      for (final s in l.screens) {
        if (s.visual == null) plain++;
        if (s.visual?.kind == 'tap') expect(s.visual!.items, isNotEmpty);
      }
    }
    expect(plain, 0);
  });

  testWidgets('词语屏：点词语出提示并朗读，喇叭可点', (tester) async {
    final lesson = _learn().lessons.first;
    final wordIdx = lesson.screens.indexWhere((s) => s.type == 'word');
    final said = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: LearnPage(
          lesson: lesson,
          startScreen: wordIdx,
          onComplete: () {},
          onSpeak: said.add,
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('learn-demo-prompt')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('learn-demo-0')));
    await tester.pump();
    expect(find.byKey(const ValueKey('learn-demo-note')), findsOneWidget);
    expect(said, isNotEmpty);
    await tester.pump(const Duration(seconds: 5));
    said.clear();
    await tester.tap(find.byKey(const ValueKey('learn-speaker')));
    await tester.pump();
    expect(said, isNotEmpty);
    await tester.pump(const Duration(seconds: 5));
  });
}
