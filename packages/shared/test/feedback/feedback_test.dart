import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

FeedbackContext _ctx() => FeedbackContext(
  subject: 'math',
  targetKind: FeedbackTargetKind.game,
  targetId: 'match-1',
  unit: 'u1',
  lesson: 'l2',
  sceneId: 'q3',
  recentOps: ['a1', 'a2', 'a3', 'a4', 'a5', 'a6'],
  elements: const [FeedbackElement('stem', '题目'), FeedbackElement('ans', '答案')],
  answerCandidates: const ['12', '13'],
);

Widget _host(FeedbackRole role, FeedbackClient c, {VoidCallback? onOpen}) =>
    MaterialApp(
      home: Scaffold(
        body: Stack(
          children: [
            const Center(child: Text('操作区', key: Key('playArea'))),
            Align(
              alignment: Alignment.topRight,
              child: FeedbackButton(
                role: role,
                client: c,
                onOpen: onOpen,
                contextBuilder: _ctx,
                templates: const FeedbackTemplatePack(
                  commonErrors: [FeedbackElement('calc', '得数')],
                ),
              ),
            ),
          ],
        ),
      ),
    );

void main() {
  test('最近操作至多 5 步；缺位置判断', () {
    expect(_ctx().recentOps, ['a2', 'a3', 'a4', 'a5', 'a6']);
    final none = FeedbackContext(
      subject: 'math',
      targetKind: FeedbackTargetKind.video,
      targetId: 'f',
    );
    expect(none.hasPosition, isFalse);
    expect(none.copyWith(positionSec: 3).hasPosition, isTrue);
  });

  test('依据：老师不能选我不确定，评价要理由', () {
    FeedbackSubmission s(FeedbackRole r, String e) => FeedbackSubmission(
      role: r,
      context: _ctx(),
      type: FeedbackType.correction,
      wrongTarget: 'ans',
      wrongKind: FeedbackWrongKind.wrongAnswer,
      expected: e,
    );
    expect(s(FeedbackRole.student, feedbackUnsure).missing(), isEmpty);
    expect(s(FeedbackRole.teacher, feedbackUnsure).missing(), ['应该是什么']);
    final r = FeedbackSubmission(
      role: FeedbackRole.student,
      context: _ctx(),
      type: FeedbackType.rating,
      rating: FeedbackRating.bad,
    );
    expect(r.missing(), ['理由']);
    expect(s(FeedbackRole.teacher, '12').toJson()['recent_ops'], [
      'a2',
      'a3',
      'a4',
      'a5',
      'a6',
    ]);
  });

  testWidgets('入口不挡操作区；全程点选提交，带正确位置', (t) async {
    final c = FakeFeedbackClient();
    var opened = 0;
    await t.pumpWidget(_host(FeedbackRole.student, c, onOpen: () => opened++));
    final btn = t.getRect(find.byKey(const Key('feedbackButton')));
    final area = t.getRect(find.byKey(const Key('playArea')));
    expect(btn.overlaps(area), isFalse);
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    expect(opened, 1);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('请不要写姓名和电话'), findsOneWidget);
    await t.tap(find.text('提交'));
    await t.pump();
    expect(find.textContaining('还差'), findsOneWidget);
    expect(c.submitted, isEmpty);
    await t.tap(find.byKey(const Key('target:答案')));
    await t.tap(find.byKey(const Key('kind:答案不对')));
    await t.tap(find.byKey(const Key('expected:我不确定')));
    await t.pump();
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    expect(c.submitted.length, 1);
    final j = c.submitted.single.toJson();
    expect(j['subject'], 'math');
    expect(j['target_id'], 'match-1');
    expect(j['scene_id'], 'q3');
    expect(j['wrong_target'], 'ans');
    expect(j['expected'], feedbackUnsure);
    expect(find.text('谢谢你，已收到！'), findsOneWidget);
  });

  testWidgets('老师版：没有我不确定，有教材页码；好例子可点开', (t) async {
    final c = FakeFeedbackClient();
    await t.pumpWidget(_host(FeedbackRole.teacher, c));
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    expect(find.text('我不确定'), findsNothing);
    expect(find.textContaining('教材第'), findsOneWidget);
    expect(find.byKey(const Key('feedbackExample')), findsNothing);
    await t.tap(find.byKey(const Key('feedbackExampleToggle')));
    await t.pump();
    expect(find.byKey(const Key('feedbackExample')), findsOneWidget);
    await t.tap(find.byKey(const Key('target:得数')));
    await t.tap(find.byKey(const Key('kind:答案不对')));
    await t.tap(find.byKey(const Key('expected:12')));
    await t.tap(find.byKey(const Key('page:21-40')));
    await t.pump();
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    expect(c.submitted.single.toJson()['textbook_page'], '21-40');
    expect(c.submitted.single.role, FeedbackRole.teacher);
  });

  testWidgets('评价：只选好坏不行，要理由；超限与失败有提示', (t) async {
    final c = FakeFeedbackClient(result: FeedbackResult.rateLimited);
    await t.pumpWidget(_host(FeedbackRole.parent, c));
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('typeRating')));
    await t.pump();
    await t.tap(find.byKey(const Key('rating:不好')));
    await t.tap(find.text('提交'));
    await t.pump();
    expect(find.textContaining('理由'), findsWidgets);
    expect(c.submitted, isEmpty);
    await t.tap(find.byKey(const Key('reason:太难')));
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    expect(find.textContaining('明天再来'), findsOneWidget);
    c.result = FeedbackResult.failed;
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    expect(find.textContaining('稍后再试'), findsOneWidget);
    c.result = FeedbackResult.queued;
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    expect(find.textContaining('已保存，会再试'), findsOneWidget);
    expect(find.textContaining('已收到'), findsNothing);
  });

  testWidgets('学生版短句有图标，老师版没有', (t) async {
    for (final role in [FeedbackRole.student, FeedbackRole.teacher]) {
      await t.pumpWidget(_host(role, FakeFeedbackClient()));
      await t.tap(find.byKey(const Key('feedbackButton')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('icon:这里的＿＿错了')),
        role == FeedbackRole.student ? findsOneWidget : findsNothing,
      );
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('golden 学生版纠错表单', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: FeedbackSheet(
            role: FeedbackRole.student,
            client: FakeFeedbackClient(),
            context: _ctx(),
          ),
        ),
      ),
    );
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/feedback_sheet_student.png'),
    );
  });
}
