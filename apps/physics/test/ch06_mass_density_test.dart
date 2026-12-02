import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch06_mass_density_page.dart';
import 'package:lelexue_physics/ch06_mass_density_questions.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

void main() {
  test('第六章概念关共 7 题，每题选项唯一且正确答案在范围内', () {
    expect(ch06MassDensityQuestions.length, 7);
    for (final q in ch06MassDensityQuestions) {
      expect(q.options.length, greaterThanOrEqualTo(2));
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      expect(q.section, anyOf(1, 2));
    }
  });

  test('判题：只有正确选项判对', () {
    for (final q in ch06MassDensityQuestions) {
      expect(q.judge(q.correctIndex), isTrue);
      for (var i = 0; i < q.options.length; i++) {
        if (i != q.correctIndex) expect(q.judge(i), isFalse, reason: q.prompt);
      }
    }
  });

  testWidgets('入口可进入第六章概念关，答对第一题给出正向反馈', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('test-student'),
          subject: SubjectCode.physics,
          onExit: () {},
        ),
      ),
    );
    await tester.tap(find.text('第六章 概念关：质量与密度'));
    await tester.pumpAndSettle();
    expect(find.byType(Ch06MassDensityPage), findsOneWidget);

    await tester.tap(
      find.byKey(
        Key('ch6md-option-${ch06MassDensityQuestions.first.correctIndex}'),
      ),
    );
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);
  });

  testWidgets('选错给出追问，且只能作答一次', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Ch06MassDensityPage()));
    expect(find.textContaining('第 1 / 7 题'), findsOneWidget);

    final q = ch06MassDensityQuestions.first;
    final wrong = [
      for (var i = 0; i < q.options.length; i++)
        if (i != q.correctIndex) i,
    ].first;
    await tester.tap(find.byKey(Key('ch6md-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('先看清单位'), findsOneWidget);

    await tester.tap(
      find.byKey(Key('ch6md-option-${q.correctIndex}')),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(find.textContaining('回答正确'), findsNothing);
    expect(find.text('下一题'), findsOneWidget);
  });
}
