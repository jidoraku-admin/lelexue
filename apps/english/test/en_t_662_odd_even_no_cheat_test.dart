import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/textbook_activity_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-662：U6 单双数——奇偶规则不再一直印在题面上，选错一次后才提示。
Map<String, dynamic> _data() => jsonDecode(
  File('assets/data/pep/textbook_activities.json').readAsStringSync(),
) as Map<String, dynamic>;

Map<String, String> _answers(String unit, String act) => {
  for (final q
      in (((_data()['units'] as Map)[unit] as Map)[act] as Map)['questions']
          as List)
    'activity-q-${(q as Map)['id']}': q['answer'] as String,
};

Future<void> _open(
  WidgetTester tester,
  String unit,
  String act,
  double width,
) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: TextbookActivityPage(
        assetPath: 'assets/data/pep/$unit.json',
        activity: act,
      ),
    ),
  );
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find
        .byKey(const ValueKey('activity-instruction'))
        .evaluate()
        .isNotEmpty) {
      break;
    }
  }
}

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('单双数：开始只问「odd 还是 even」，选错后才出规则提示', (tester) async {
    await _open(tester, 'unit6', 'odd_even', 390);
    final answers = _answers('unit6', 'odd_even');
    String instruction() => tester
        .widget<Text>(find.byKey(const ValueKey('activity-instruction')))
        .data!;
    // 找到第一道分类题（选项是 odd/even）。
    expect(instruction(), isNot(contains('1、3、5、7、9')));
    final key = answers.keys.firstWhere(
      (k) => find.byKey(ValueKey(k)).evaluate().isNotEmpty,
    );
    final right = answers[key]!;
    if (right == 'odd' || right == 'even') {
      final wrong = right == 'odd' ? 'even' : 'odd';
      expect(instruction(), contains('odd'));
      await tester.tap(find.byKey(ValueKey('activity-option-$wrong')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(instruction(), contains('1、3、5、7、9'));
    }
    expect(tester.takeException(), isNull);
  });
}
