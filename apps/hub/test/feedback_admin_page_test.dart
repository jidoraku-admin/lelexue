import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/feedback_admin_page.dart';
import 'package:material_ui/material_ui.dart';

FeedbackItem _item(int id,
        {String role = 'student',
        String category = 'content_error',
        bool evidence = true,
        String status = 'new',
        String? expected = '3',
        String subject = 'math'}) =>
    FeedbackItem(
      id: id,
      subject: subject,
      position: '第1单元 / 第2课 / 12 秒',
      category: category,
      submitterRole: role,
      kind: 'correction',
      wrongKind: 'wrong_answer',
      expected: expected,
      reasons: const [],
      textbookPage: role == 'teacher' ? '45' : null,
      evidenceComplete: evidence,
      text: '原文$id',
      status: status,
    );

class _Fake implements FeedbackAdminClient {
  _Fake(this.items);
  List<FeedbackItem> items;
  final calls = <String>[];
  FeedbackFilter? lastFilter;

  @override
  Future<List<FeedbackItem>> list(FeedbackFilter f) async {
    lastFilter = f;
    return items;
  }

  @override
  Future<void> decide(int id, String decision,
      {String? note, String? owner}) async {
    calls.add('$decision:$id:$note:$owner');
  }

  @override
  Future<void> markDone(int id) async => calls.add('done:$id');
}

void main() {
  test('排序：老师内容错误 > 依据齐全 > 其他，同级新的在前', () {
    final s = sortFeedback([
      _item(1, evidence: false),
      _item(2),
      _item(3, role: 'teacher', evidence: false),
      _item(4, evidence: false),
    ]);
    expect(s.map((e) => e.id), [3, 2, 4, 1]);
  });

  testWidgets('非运营（无令牌）不显示审核页', (t) async {
    await t.pumpWidget(MaterialApp(
        home: FeedbackAdminGate(
            operatorToken: null, clientFor: (_) => _Fake([]))));
    expect(find.text('纠错与评价审核'), findsNothing);
  });

  testWidgets('列表显示字段、unsure 标注，且不显示账号', (t) async {
    final fake = _Fake([
      _item(1, role: 'teacher'),
      _item(2, expected: 'unsure', evidence: false),
    ]);
    await t.pumpWidget(MaterialApp(
        home: FeedbackAdminGate(operatorToken: 'tok', clientFor: (_) => fake)));
    await t.pumpAndSettle();
    expect(find.text('提交人不确定正确答案'), findsOneWidget);
    expect(find.textContaining('教材页码：45'), findsOneWidget);
    expect(find.textContaining('依据：缺'), findsOneWidget);
    expect(find.textContaining('原文1'), findsOneWidget);
    expect(find.textContaining('账号'), findsNothing);
  });

  testWidgets('采用必须有改法与归属；不采用、重复、已处理', (t) async {
    final fake = _Fake([_item(1), _item(2, status: 'adopted')]);
    await t.pumpWidget(MaterialApp(home: FeedbackAdminPage(client: fake)));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('adopt-1')));
    await t.pumpAndSettle();
    expect(
        t.widget<TextButton>(find.byKey(const Key('adopt-confirm'))).onPressed,
        isNull);
    await t.enterText(find.byKey(const Key('adopt-note')), '改成4');
    await t.tap(find.byKey(const Key('adopt-owner')));
    await t.pumpAndSettle();
    await t.tap(find.text('数学').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('adopt-confirm')));
    await t.pumpAndSettle();
    expect(fake.calls, ['adopted:1:改成4:math']);

    await t.tap(find.byKey(const Key('reject-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('dup-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('done-2')));
    await t.pumpAndSettle();
    expect(fake.calls.skip(1),
        ['rejected:1:null:null', 'duplicate:1:null:null', 'done:2']);
  });

  testWidgets('按科目筛选会带入过滤条件', (t) async {
    final fake = _Fake([_item(1)]);
    await t.pumpWidget(MaterialApp(home: FeedbackAdminPage(client: fake)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('f-subject')));
    await t.pumpAndSettle();
    await t.tap(find.text('数学').last);
    await t.pumpAndSettle();
    expect(fake.lastFilter?.subject, 'math');
  });
}
