import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

  test('身份服务返回的小驼峰字段能解析（科目、位置、身份、依据齐全）', () {
    final it = FeedbackItem.fromJson({
      'id': 7,
      'subject': 'english',
      'unit': 'u1',
      'targetId': 'story_player',
      'positionSec': 12,
      'submitterRole': 'teacher',
      'kind': 'correction',
      'wrongKind': 'wrong_answer',
      'expected': '',
      'expectedUnsure': true,
      'textbookPage': 45,
      'reasons': ['a'],
      'evidenceComplete': true,
      'category': 'content_error',
      'status': 'new',
    });
    expect(it.submitterRole, 'teacher');
    expect(it.position, 'u1 / story_player / 12 秒');
    expect(it.evidenceComplete, isTrue);
    expect(it.expected, '提交人不确定正确答案');
    expect(it.textbookPage, '45');
  });

  testWidgets('运营入口：输入令牌后读 /admin/feedback（带运营令牌头）并显示列表', (tester) async {
    final calls = <String>[];
    String? tokenSeen;
    final mock = MockClient((r) async {
      calls.add('${r.method} ${r.url.path}');
      tokenSeen = r.headers['X-Lelexue-Operator-Token'];
      if (r.method == 'GET') {
        return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 3,
                  'subject': 'math',
                  'submitterRole': 'student',
                  'category': 'content_error',
                  'evidenceComplete': true,
                  'text': '原文3',
                  'status': 'new'
                }
              ],
              'page': 1,
              'pageSize': 50,
              'total': 1
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }
      return http.Response('{}', 200);
    });
    await tester.pumpWidget(MaterialApp(
        home: FeedbackAdminEntryPage(baseUrl: 'https://x.test/api/identity', client: mock)));
    expect(find.byKey(const Key('adminTokenField')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('adminTokenField')), 'op-token');
    await tester.tap(find.byKey(const Key('adminTokenGo')));
    await tester.pumpAndSettle();
    expect(calls.first, 'GET /api/identity/admin/feedback');
    expect(tokenSeen, 'op-token');
    expect(find.textContaining('原文3'), findsWidgets);
  });
}
