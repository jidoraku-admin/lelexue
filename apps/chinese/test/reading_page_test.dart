import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chinese/domain/reading_session.dart';
import 'package:lelexue_chinese/ui/reading_page.dart';
import 'package:shared/game_kit/game_kit.dart';

ReadingData loadReading() => ReadingData.fromJson(
  (jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>)['stepD_reading']
      as Map<String, dynamic>,
);

void main() {
  testWidgets('阅读选择：先选错、再选对，进度加一并上报', (tester) async {
    final data = loadReading();
    final answers = <GameAnswer>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ReadingPage(data: data, onAnswer: answers.add),
      ),
    );

    final q = data.questions.first;
    final wrong = (q.answerIndex + 1) % q.options.length;
    await tester.tap(find.byKey(ValueKey('reading-option-$wrong')));
    await tester.pump();
    expect(find.text('再读一读短文，再选一次'), findsOneWidget);
    expect(answers.single.correct, isFalse);
    expect(answers.single.itemId, q.id);

    await tester.tap(find.byKey(ValueKey('reading-option-${q.answerIndex}')));
    await tester.pump();
    expect(find.text('对了！'), findsOneWidget);
    expect(answers.last.correct, isTrue);
    expect(find.text('已完成 1 / ${data.questions.length}'), findsOneWidget);
  });
}
