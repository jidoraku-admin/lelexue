import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/workshop_bridge_session.dart';
import 'package:lelexue_chinese/ui/char_card_view.dart';
import 'package:lelexue_chinese/ui/workshop_bridge_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show ChoiceState, ChoiceTile;

import 'volume_paths.dart';

UnitLearn _learn() => UnitLearn.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

CharCard _card(String ch) => _learn().lessons
    .expand((l) => l.charCards.values)
    .firstWhere((c) => c.char == ch);

void main() {
  test('数据：有 workshopQuestion 的字候选含本字，无则为空', () {
    final cards = _learn().lessons.expand((l) => l.charCards.values).toList();
    final with_ = cards.where((c) => c.workshop != null).toList();
    expect(with_, isNotEmpty);
    for (final c in with_) {
      expect(c.workshop!.options, contains(c.char));
      expect(c.workshop!.options.length, greaterThanOrEqualTo(2));
      expect(c.workshop!.reason, isNotEmpty);
    }
    expect(cards.any((c) => c.workshop == null), isTrue);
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
    await t.tap(find.byKey(const ValueKey('bridge-back')));
    await t.pumpAndSettle();
    expect(find.byType(WorkshopBridgePage), findsNothing);
  });
}
