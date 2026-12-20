import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/grammar_note.dart';
import 'package:lelexue_english/domain/sentence_card.dart';

void main() {
  final notes = [
    GrammarNote(
      id: 'g1',
      point: 'p',
      explanation: 'e',
      patterns: ['A ___.'],
    ),
  ];
  final cards = [SentenceCard(pattern: 'A ___.', usage: 'u', examples: ['A b.'])];

  test('语法讲解映射的句型都在句型讲解卡中', () {
    expect(unmappedPatterns(notes, cards), isEmpty);
    expect(unmappedPatterns(notes, []), ['A ___.']);
  });

  test('按句型取讲解', () {
    expect(grammarNotesForPattern('A ___.', notes).single.id, 'g1');
    expect(grammarNotesForPattern('B.', notes), isEmpty);
  });

  test('空讲解被拒绝', () {
    expect(
      () => GrammarNote(id: 'x', point: 'p', explanation: '', patterns: ['a']),
      throwsArgumentError,
    );
  });
}
