import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/char_build_data.dart';
import 'package:lelexue_chinese/ui/char_build_page.dart';
import 'package:shared/game_kit/game_kit.dart';

import 'volume_paths.dart';

List<CharBuildItem> _items() => parseCharBuildItems(
  jsonDecode(File('$testVolumeDir/chinese-unit1-charbuild-items.json').readAsStringSync())
      as Map<String, dynamic>,
).take(2).toList();

void main() {
  testWidgets('不拖直接提交 → 讲解卡，不扣分；无计时控件；返回不崩', (tester) async {
    final answers = <GameAnswer>[];
    await tester.pumpWidget(
      MaterialApp(home: CharBuildPage(items: _items(), onAnswer: answers.add)),
    );
    expect(find.byKey(const ValueKey('build-prompt')), findsOneWidget);
    expect(find.textContaining('秒'), findsNothing);
    await tester.tap(find.text('拼好了'));
    await tester.pump();
    expect(find.byKey(const ValueKey('build-wrong')), findsOneWidget);
    expect(answers.single.correct, isFalse);
    await tester.tap(find.text('我知道了'));
    await tester.pump();
    expect(find.byKey(const ValueKey('build-wrong')), findsNothing);
  });

  testWidgets('点选部件再点字格拼对 → 出现「你拼出了」和字理', (tester) async {
    final items = _items();
    final answers = <GameAnswer>[];
    await tester.pumpWidget(
      MaterialApp(home: CharBuildPage(items: items, onAnswer: answers.add)),
    );
    final it = items.first;
    for (final e in it.solution.entries) {
      await tester.tap(find.text(e.value));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('slot-${e.key}')));
      await tester.pump();
    }
    await tester.tap(find.text('拼好了'));
    await tester.pump();
    expect(find.byKey(const ValueKey('build-correct')), findsOneWidget);
    expect(find.textContaining('你拼出了「${it.char}」'), findsOneWidget);
    expect(answers.single.correct, isTrue);
    await tester.tap(find.byKey(const ValueKey('build-next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('build-correct')), findsNothing);
  });
}
