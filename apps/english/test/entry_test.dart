import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/entry.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:lelexue_english/domain/student_identity.dart';
import 'package:lelexue_english/ui/english_session.dart';

void main() {
  testWidgets('返回键调用 onExit，且不直接弹出路由', (tester) async {
    var exits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => buildSubjectEntry(
                  userId: UserId('stu-001'),
                  subject: SubjectCode.english,
                  onExit: () => exits++,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(exits, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(exits, 1);
  });

  testWidgets('入口把 hub 传入的 UserId 提供给子树', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('stu-001'),
          subject: SubjectCode.english,
          onExit: () {},
        ),
      ),
    );
    final ctx = tester.element(find.byType(EnglishSession));
    expect(EnglishSession.identityOf(ctx).userId, 'stu-001');
  });

  testWidgets('没有会话时返回无身份，不伪造', (tester) async {
    late StudentIdentity id;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(builder: (c) {
          id = EnglishSession.identityOf(c);
          return const SizedBox();
        }),
      ),
    );
    expect(id.userId, isNull);
  });

  test('HubStudentIdentity 拒绝空白 UserId', () {
    expect(() => HubStudentIdentity(' '), throwsArgumentError);
    expect(HubStudentIdentity('stu-9').userId, 'stu-9');
  });
}
