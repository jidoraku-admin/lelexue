import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/error_explanation.dart';
import 'package:lelexue_english/domain/immediate_feedback.dart';
import 'package:lelexue_english/domain/knowledge_points.dart';

void main() {
  const kp = KnowledgePoint(id: 'k1', name: '问候时段', pattern: 'Good morning.');

  test('答错指向知识点，附题目讲解与错因卡', () {
    final f = buildImmediateFeedback(
      correct: false,
      explanation: '早上用 Good morning。',
      knowledgePoint: kp,
      bank: ErrorExplanationBank({
        ErrorKind.wordChoice: ErrorExplanation(
          kind: ErrorKind.wordChoice,
          rule: '先看清题目给的场合。',
          correctUsage: 'Good morning.',
          whyWrong: '选的词和场合对不上。',
        ),
      }),
      errorKind: ErrorKind.wordChoice,
    );
    expect(f.correct, false);
    expect(f.headline, contains('问候时段'));
    expect(f.headline, isNot(contains('再想想')));
    expect(f.detail, '早上用 Good morning。');
    expect(f.errorExplanation?.kind, ErrorKind.wordChoice);
  });

  test('答错且无知识点、无讲解时仍有兜底文字', () {
    final f = buildImmediateFeedback(correct: false, explanation: ' ');
    expect(f.headline, isNotEmpty);
    expect(f.detail, isNull);
    expect(f.errorExplanation, isNull);
  });

  test('答对给语境解释；无解释时只说答对了', () {
    final a = buildImmediateFeedback(
      correct: true,
      explanation: '早上见面说 Good morning。',
    );
    expect(a.headline, contains('Good morning'));
    expect(a.errorExplanation, isNull);
    expect(
      buildImmediateFeedback(correct: true, explanation: '').headline,
      '答对了！',
    );
  });
}
