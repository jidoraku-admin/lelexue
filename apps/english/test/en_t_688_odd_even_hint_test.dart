import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/textbook_activity_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-688：U6 单双数——补数列、找单双数答错时给对症提示（不再只有「再想想」）。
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
  final byKey = {
    for (final q in qs)
      'activity-q-${(q as Map)['id']}': q.cast<String, dynamic>(),
  };

  testWidgets('每种题答错一次：补数列提示「加 2」，找单双数提示 odd/even 清单', (tester) async {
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
    final seen = <String>{};
    for (var step = 0; step < 12; step++) {
      final key = byKey.keys.firstWhere(
        (k) => find.byKey(ValueKey(k)).evaluate().isNotEmpty,
      );
      final q = byKey[key]!;
      final kind = q['kind'] as String;
      final answer = q['answer'] as String;
      final wrong = [
        for (final o in q['options'] as List) (o as Map)['id'] as String,
      ].firstWhere((id) => id != answer);
      await tester.tap(find.byKey(ValueKey('activity-option-$wrong')));
      await tester.pump(const Duration(milliseconds: 200));
      final notice = find.byKey(const ValueKey('activity-notice'));
      expect(notice, findsOneWidget);
      final text = tester.widget<Text>(notice).data ?? '';
      if (kind == 'seq') {
        expect(text, contains('加 2'));
        final sq = q['seq'] as List;
        final g = sq.indexOf(null);
        if (g > 0) expect(text, contains('左边是 ${sq[g - 1]}'));
        if (g < sq.length - 1) expect(text, contains('右边是 ${sq[g + 1]}'));
        seen.add('seq');
      } else if (kind == 'pick') {
        final parity = '${q['parity']}';
        if (parity.startsWith('not-')) {
          expect(text, contains('不是'));
          expect(text, contains(parity == 'not-odd' ? 'odd' : 'even'));
        } else {
          expect(text, contains('odd'));
        }
        seen.add('pick');
      }
      await tester.tap(find.byKey(ValueKey('activity-option-$answer')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('activity-next')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(seen, {'seq', 'pick'});
  });
}
