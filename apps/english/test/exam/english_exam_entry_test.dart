import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/exam/english_exam.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/exam.dart';



void main() {
  test('单元编号与课编号转换', () {
    expect(englishExamUnitId('Unit 3'), 'u03');
    expect(englishExamUnitId('Unit 12'), 'u12');
    expect(englishExamUnitId('Revision'), isNull);
    expect(englishExamLessonRef('u1-b'), (unit: 1, lesson: 2));
    expect(englishExamLessonRef('x'), isNull);
    expect(englishExamItemFiles('u02').first, endsWith('en-pep-g3a-unit02-exam-items.json'));
  });

  test('读到本册考试配置和每个单元的题', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final spec = await loadEnglishExamSpec();
    expect(spec.volume, 'g3a');
    final bank = await loadEnglishExamBank(['u01']);
    expect(bank, isNotEmpty);
    expect(bank.any((q) => q.params['audio'] != null), isTrue, reason: 'u01 有听音题');
  });

  testWidgets('听音题显示「听一听」，普通题不显示', (t) async {
    final listen = const ExamQuestion(
      id: 'a', kpId: 'k', unitId: 'u01', kind: 'choice', prompt: '听', answers: ['x'],
      options: ['x', 'y'], params: {'audio': 'audio/nice.wav'},
    );
    final plain = const ExamQuestion(
      id: 'b', kpId: 'k', unitId: 'u01', kind: 'choice', prompt: '看', answers: ['x'], options: ['x', 'y'],
    );
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    final w = englishExamFigure(ctx, listen);
    expect(w, isNotNull);
    expect(englishExamFigure(ctx, plain), isNull);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: w)));
    expect(find.byKey(const Key('exam-audio-play')), findsOneWidget);
    expect(find.text('听一听'), findsOneWidget);
    await expectLater(find.byType(Scaffold).first, matchesGoldenFile('goldens/exam_audio_button.png'));
  });


}
