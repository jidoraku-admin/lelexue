import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_sound_use_page.dart';
import 'package:lelexue_physics/ch02_sound_use_questions.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

void main() {
  test('第二章应用关共 5 题，每题只有一个正确选项且在范围内', () {
    expect(ch02SoundUseQuestions.length, 5);
    for (final q in ch02SoundUseQuestions) {
      expect(q.options.length, greaterThanOrEqualTo(2));
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
    }
  });

  test('判题：只有正确选项判对', () {
    final q = ch02SoundUseQuestions.first;
    expect(q.judge(q.correctIndex), isTrue);
    for (var i = 0; i < q.options.length; i++) {
      if (i != q.correctIndex) expect(q.judge(i), isFalse);
    }
  });

  testWidgets('入口可进入第二章应用关，并答对第一题', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('test-student'),
          subject: SubjectCode.physics,
          onExit: () {},
        ),
      ),
    );
    await tester.tap(find.text('第二章 应用关：声的利用与噪声控制'));
    await tester.pumpAndSettle();
    expect(find.byType(Ch02SoundUsePage), findsOneWidget);

    await tester.tap(
      find.byKey(
        Key('ch2s3-option-${ch02SoundUseQuestions.first.correctIndex}'),
      ),
    );
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);
  });

  testWidgets('选错给出追问，且只能作答一次', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Ch02SoundUsePage()));
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

    final q = ch02SoundUseQuestions.first;
    final wrong = [
      for (var i = 0; i < q.options.length; i++)
        if (i != q.correctIndex) i,
    ].first;
    await tester.tap(find.byKey(Key('ch2s3-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('你觉得是哪里不一样'), findsOneWidget);

    await tester.tap(
      find.byKey(Key('ch2s3-option-${q.correctIndex}')),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(find.textContaining('回答正确'), findsNothing);
    expect(find.text('下一题'), findsOneWidget);
  });
}
