import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/exam/english_exam_flow.dart';
import 'package:shared/exam.dart';

// EN-T-760：听音考题题干上方有「听录音」「慢速」键；普通题没有。
void main() {
  const listen = ExamQuestion(
    id: 'l',
    kpId: 'k',
    unitId: 'u01',
    kind: 'choice',
    prompt: 'x',
    answers: ['a'],
    options: ['a', 'b'],
    params: {'audioLabel': 'nice'},
  );
  const plain = ExamQuestion(
    id: 'p',
    kpId: 'k',
    unitId: 'u01',
    kind: 'choice',
    prompt: 'x',
    answers: ['a'],
    options: ['a', 'b'],
  );

  testWidgets('听音题出两个播放键，普通题不出', (tester) async {
    SpeechPlayer.enabled = false;
    final player = SpeechPlayer();
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            ctx = c;
            return Scaffold(body: englishExamFigure(c, listen, player));
          },
        ),
      ),
    );
    expect(find.byKey(const Key('exam-listen-play')), findsOneWidget);
    expect(find.byKey(const Key('exam-listen-slow')), findsOneWidget);
    await tester.tap(find.byKey(const Key('exam-listen-play')));
    await tester.tap(find.byKey(const Key('exam-listen-slow')));
    expect(englishExamFigure(ctx, plain, player), isNull);
    SpeechPlayer.enabled = true;
  });
}
