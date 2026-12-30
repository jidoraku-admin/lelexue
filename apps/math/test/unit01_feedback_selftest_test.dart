import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';

// MA-06-d 自测：用真实数据文件逐题核对「答错显示该题提示、立即重试可用」。
const _dataPath = '../../docs/data/math-g3-unit01-items.json';

void main() {
  final items = parseUnit01Items(File(_dataPath).readAsStringSync());

  test('第 1 单元共 20 题，每题都有「视视：」提示', () {
    expect(items.length, 20);
    for (final i in items) {
      expect(i.hint, isNotNull, reason: i.id);
      expect(i.hint!.startsWith('视视：'), isTrue, reason: i.id);
    }
  });

  for (final item in items) {
    testWidgets('${item.id}：答错显示本题提示，立即重试答对', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Unit01Page(items: [item], showConcepts: false)),
        ),
      );
      await tester.tap(find.byKey(Key('option-${item.distractors.first}')));
      await tester.pump();
      expect(find.textContaining(item.hint!), findsOneWidget);
      await tester.tap(find.byKey(Key('option-${item.answer}')));
      await tester.pump();
      expect(find.textContaining(item.hint!), findsNothing);
      expect(find.byKey(const Key('feedback')), findsOneWidget);
    });
  }
}
