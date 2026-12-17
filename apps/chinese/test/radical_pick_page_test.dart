import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/ui/radical_pick_page.dart';
import 'package:shared/game_kit/game_kit.dart';

ChineseUnitData loadData() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  testWidgets('偏旁选字：先点错、再点对，进度加一并上报', (tester) async {
    final answers = <GameAnswer>[];
    final config = buildRadicalPickConfig(
      loadData(),
      answers.add,
      random: Random(3),
    );
    await tester.pumpWidget(MaterialApp(home: RadicalPickPage(config: config)));

    final q = config.questions.first;
    final wrong = q.options.firstWhere((o) => o.id != q.answer.id);
    await tester.tap(find.byKey(ValueKey('option-${wrong.id}')));
    await tester.pump();
    expect(find.text('这个字的偏旁不一样，先看讲解，点「继续」稍后再来一次'), findsOneWidget);
    expect(answers.single.correct, isFalse);

    // A2：答错后选项暂停，点「继续」题目移到队尾，下一题上来。
    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pump();
    expect(find.byKey(const ValueKey('continue')), findsNothing);
    final q2 = config.questions[1];
    await tester.tap(find.byKey(ValueKey('option-${q2.answer.id}')));
    await tester.pump();
    expect(find.text('对了！'), findsOneWidget);
    expect(answers.last.correct, isTrue);
    expect(find.text('已完成 1 / ${config.questions.length}'), findsOneWidget);
  });
}
