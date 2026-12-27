import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/textbook_activity_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-686：U6 数一数——去掉超出本册词表的 heads/toes/wings，改成课本「How many apples?」式数苹果、香蕉；整局玩到结算。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  final data = jsonDecode(
    File('assets/data/pep/textbook_activities.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final qs =
      ((((data['units'] as Map)['unit6'] as Map)['count_parts']
              as Map)['questions']
          as List);

  test('题目不再含 heads/toes/wings，全是 apples/bananas/children/spider legs', () {
    final prompts = {for (final q in qs) (q as Map)['prompt']};
    for (final bad in [
      'How many heads?',
      'How many toes?',
      'How many wings?',
    ]) {
      expect(prompts, isNot(contains(bad)));
    }
    expect(prompts, containsAll(['How many apples?', 'How many bananas?']));
    for (final q in qs) {
      final m = (q as Map).cast<String, dynamic>();
      if (m['who'] == 'things') {
        expect(m['answer'], '${m['groups']}');
      }
    }
  });

  testWidgets('整局：数苹果香蕉孩子，每题答对，走到结算', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final answers = {
      for (final q in qs)
        'activity-q-${(q as Map)['id']}': q['answer'] as String,
    };
    await tester.pumpWidget(
      const MaterialApp(
        home: TextbookActivityPage(
          assetPath: 'assets/data/pep/unit6.json',
          activity: 'count_parts',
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
    for (var step = 0; step < 12; step++) {
      if (find.byKey(const ValueKey('activity-result')).evaluate().isNotEmpty) {
        break;
      }
      final key = answers.keys.firstWhere(
        (k) => find.byKey(ValueKey(k)).evaluate().isNotEmpty,
      );
      await tester.tap(find.byKey(ValueKey('activity-option-${answers[key]}')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('activity-next')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const ValueKey('activity-result')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
