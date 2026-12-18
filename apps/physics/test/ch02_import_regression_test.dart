import 'support/lamp_texts_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

// PH-117：第二单元数据导入回归。第二章数据关卡只靠 levels.json 登记 + 数据文件，
// 经通用 ChoiceLevelPage 完整通关，不依赖任何第二章专用 Dart 代码（0025 第 2 点）。
void main() {
  const loader = ChoiceLevelLoader();
  final index =
      loader.parseIndex(File('assets/pep/g8a/data/levels.json').readAsStringSync());
  final ch02 = index.where((e) => e.id.startsWith('ch02-')).toList();

  test('第二章概念关与应用关均已登记，文件名与 id 一致', () {
    expect(ch02.map((e) => e.id),
        ['ch02-sound-concept', 'ch02-sound-application']);
    for (final e in ch02) {
      expect(e.asset, 'assets/pep/g8a/data/${e.id}.json');
      expect(e.entryLabel, isNot(startsWith('第')));
    }
  });

  test('通用页面与加载器不含第二章专用分支', () {
    for (final path in [
      'lib/choice_level_page.dart',
      'lib/data/choice_level.dart',
      'lib/data/level_repository.dart',
    ]) {
      expect(File(path).readAsStringSync().contains('ch02'), isFalse,
          reason: path);
    }
  });

  for (final e in ch02) {
    testWidgets('${e.id}：不改代码，用通用页面按标准答案全部通关', (tester) async {
      final level = loader.parseLevel(File(e.asset).readAsStringSync());
      await tester.pumpWidget(MaterialApp(home: ChoiceLevelPage(lampTexts: testLampTexts, level: level)));
      final n = level.questions.length;
      for (var i = 0; i < n; i++) {
        expect(find.textContaining('第 ${i + 1} / $n 题'), findsOneWidget);
        final key = Key('choice-option-${level.questions[i].correctIndex}');
        await tester.tap(find.byKey(key));
        await tester.pump();
        expect(find.textContaining('回答正确'), findsOneWidget);
        await tester.tap(find.text('下一题'));
        await tester.pump();
      }
      expect(find.text('本关结束：答对 $n / $n'), findsOneWidget);
    });
  }
}
