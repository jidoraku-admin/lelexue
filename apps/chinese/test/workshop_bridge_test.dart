import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/workshop_bridge_session.dart';
import 'package:lelexue_chinese/ui/char_card_view.dart';
import 'package:lelexue_chinese/ui/workshop_bridge_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show ChoiceState, ChoiceTile, SettlementPanel;

import 'volume_paths.dart';

UnitLearn _learn() => UnitLearn.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

CharCard _card(String ch) {
  final c = _learn().lessons
      .expand((l) => l.charCards.values)
      .firstWhere((c) => c.char == ch);
  if (ch != '扬') return c;
  // CH-109：教材没有偏旁讲法，数据里不再带 workshopQuestion；
  // 工坊衔接功能仍保留，这里用内联数据验证。
  return CharCard.fromJson(ch, {
    'pinyin': c.pinyin,
    'radical': c.radical,
    'strokeCount': c.strokeCount,
    'structure': c.structure,
    'meaning': c.meaning,
    'words': c.words,
    'workshopQuestion': {
      'radical': '扌',
      'options': ['扬', '墙', '绒'],
      'reason': '提手旁表示手的动作。',
    },
  });
}

void main() {
  test('数据：教材无偏旁讲法，字卡不带 workshopQuestion；内联数据可解析', () {
    final cards = _learn().lessons.expand((l) => l.charCards.values).toList();
    expect(cards.every((c) => c.workshop == null), isTrue);
    final c = _card('扬');
    expect(c.workshop!.options, contains(c.char));
    expect(c.workshop!.reason, isNotEmpty);
  });

  test('会话：拼错不限次数、不扣分，错两次高亮，拼对完成', () {
    final c = _card('扬');
    final s = WorkshopBridgeSession(c.char, c.workshop!);
    expect(s.pick('墙'), BridgeOutcome.wrong);
    expect(s.highlightAnswer, isFalse);
    expect(s.pick('绒'), BridgeOutcome.wrong);
    expect(s.highlightAnswer, isTrue);
    expect(s.pick('墙'), BridgeOutcome.wrong);
    expect(s.pick('扬'), BridgeOutcome.correct);
    expect(s.isDone, isTrue);
    expect(s.highlightAnswer, isFalse);
  });

  testWidgets('有工坊数据的字显示按钮，无数据不显示', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CharCardView(card: _card('扬'))),
      ),
    );
    expect(find.byKey(const ValueKey('char-card-bridge')), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CharCardView(card: _card('绒'))),
      ),
    );
    expect(find.byKey(const ValueKey('char-card-bridge')), findsNothing);
  });

  testWidgets('拼一拼：拼错提示、错两次高亮、拼对显示字理并可返回', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CharCardView(card: _card('扬'))),
      ),
    );
    await t.ensureVisible(find.byKey(const ValueKey('char-card-bridge')));
    await t.tap(find.byKey(const ValueKey('char-card-bridge')));
    await t.pumpAndSettle();
    expect(find.byType(WorkshopBridgePage), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('bridge-option-墙')));
    await t.pump();
    expect(find.text('再想想它和什么有关'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('bridge-option-绒')));
    await t.pump();
    final hi = t.widget<ChoiceTile>(
      find.byKey(const ValueKey('bridge-option-扬')),
    );
    expect(hi.state, ChoiceState.selected);
    await t.tap(find.byKey(const ValueKey('bridge-option-扬')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('bridge-reason')), findsOneWidget);
    expect(find.byKey(const ValueKey('bridge-settlement')), findsOneWidget);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_workshop_bridge_settlement.png'),
    );
    await t.ensureVisible(find.text('回到课'));
    await t.tap(find.text('回到课'));
    await t.pumpAndSettle();
    expect(find.byType(WorkshopBridgePage), findsNothing);
  });
}
