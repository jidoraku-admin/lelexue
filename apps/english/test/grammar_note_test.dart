import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/grammar_note.dart';
import 'package:lelexue_english/domain/sentence_card.dart';

void main() {
  test('语法讲解映射的句型都在句型讲解卡中', () {
    expect(unmappedPatterns(unit1GrammarNotes, unit1SentenceCards), isEmpty);
  });

  test('按句型取讲解', () {
    expect(
      grammarNotesForPattern("I'm ___.", unit1GrammarNotes).single.id,
      'g-be-person',
    );
    expect(grammarNotesForPattern('Hello. / Hi.', unit1GrammarNotes), isEmpty);
  });

  test('空讲解被拒绝', () {
    expect(
      () => GrammarNote(id: 'x', point: 'p', explanation: '', patterns: ['a']),
      throwsArgumentError,
    );
  });
}
