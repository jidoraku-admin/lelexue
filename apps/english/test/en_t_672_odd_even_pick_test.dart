import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/textbook_activity_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-672：U6 单双数加「找出单数／双数」，补数列选项不再能直接排除；整局玩到结算。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  final data = jsonDecode(
    File('assets/data/pep/textbook_activities.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final qs =
      ((((data['units'] as Map)['unit6'] as Map)['odd_even']
              as Map)['questions']
          as List);
  final answers = {
    for (final q in qs) 'activity-q-${(q as Map)['id']}': q['answer'] as String,
  };

  testWidgets('整局：分类、找单双数、补数列都答对，走到结算', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: TextbookActivityPage(
          assetPath: 'assets/data/pep/unit6.json',
          activity: 'odd_even',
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
    final kinds = <String>{};
    for (var step = 0; step < 11; step++) {
      final key = answers.keys.firstWhere(
        (k) => find.byKey(ValueKey(k)).evaluate().isNotEmpty,
      );
      final text = tester
          .widget<Text>(find.byKey(const ValueKey('activity-instruction')))
          .data!;
      if (text.startsWith('哪个是')) kinds.add('pick');
      if (text.startsWith('补齐')) kinds.add('seq');
      await tester.tap(find.byKey(ValueKey('activity-option-${answers[key]}')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('activity-next')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(kinds, {'pick', 'seq'});
    expect(find.byKey(const ValueKey('activity-result')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
