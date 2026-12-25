import 'package:shared/widgets/widgets.dart' show Mascot;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/treasure_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：寻宝配对冒烟——390、1280 宽能打开、不空白，
/// 用测试题库答对能玩到结算页并显示结果。
String _bank() => jsonEncode({
  'questions': [
    for (var i = 1; i <= 3; i++)
      {
        'id': 't$i',
        'itemType': 'listen_choose',
        'stem': {'text': '听音选图$i', 'audio': 'apple'},
        'options': [
          {'text': '对'},
          {'text': '错'},
        ],
        'answer': {'kind': 'choice', 'index': 0},
        'explanation': {'text': '解释$i'},
      },
  ],
});

void main() {
  setUp(() => SpeechPlayer.enabled = false);
  for (final width in [390.0, 1280.0]) {
    testWidgets('寻宝配对：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: TreasurePage(
            assetPath: 'assets/data/pep/unit1.json',
            bankSource: _bank(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('treasure-progress')),
        findsOneWidget,
        reason: '整屏空白：没有进度',
      );
      expect(find.text('对'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('对'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('treasure-result')), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget, reason: '没有乐乐');
      expect(find.byIcon(Icons.star_rounded), findsWidgets);
      expect(find.text('回到课'), findsOneWidget);
      expect(find.text('这一局学到了什么'), findsOneWidget);
    });
  }
}
