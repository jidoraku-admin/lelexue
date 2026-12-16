import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/phonics_split.dart';
import 'package:lelexue_english/domain/vocab_card.dart';
import 'package:lelexue_english/ui/vocab_card_view.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('EN-T-255：Unit 1 每个单词都有拼读拆分，拼回与原词一致', () {
    final unit = jsonDecode(
      File('assets/data/unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final words = [for (final w in unit['words'] as List) w['en'] as String];
    expect(words, isNotEmpty);
    for (final w in words) {
      final parts = phonicsFor(w);
      expect(parts, isNotNull, reason: '缺拆分：$w');
      expect(phonicsMatches(w, parts!), isTrue, reason: w);
      for (final p in parts) {
        expect(p.letters, isNotEmpty, reason: w);
      }
    }
    expect(unit1Phonics.length, words.length, reason: '拆分表不应有多余词');
    for (final c in unit1VocabCards) {
      expect(phonicsFor(c.en), isNotNull, reason: c.en);
    }
  });

  testWidgets('词汇卡显示分色拆分：字母组合与发音一一对应', (tester) async {
    final card = unit1VocabCards.firstWhere((c) => c.en == 'hello');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VocabCardView(card: card)),
      ),
    );
    expect(find.byKey(const Key('phonics-split')), findsOneWidget);
    expect(find.byKey(const Key('phonics-letters')), findsNWidgets(4));
    expect(find.byKey(const Key('phonics-sound')), findsNWidgets(4));
    expect(find.text('ll'), findsOneWidget);
    expect(find.text('/l/'), findsOneWidget);
  });
}
