import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/data/feedback_queue.dart';
import 'package:lelexue_english/feedback_entry.dart';
import 'package:lelexue_english/ui/choose_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 「题目有问题？」此前只写本机队列，界面却说「已收到」；现在要真的发出去，并按结果提示。
void main() {
  Future<FakeFeedbackClient> pick(WidgetTester t, FeedbackResult r) async {
    SharedPreferences.setMockInitialValues({});
    final fake = FakeFeedbackClient(result: r);
    englishFeedbackClient = fake;
    // 队列用内存存储；要在用例自己的时间区里新建，免得串行链挂在真实时间上。
    FeedbackQueue.instance = FeedbackQueue(store: _MemStore());
    final qs = parseChooseBank(
      File('assets/data/pep/question_bank/unit1_choose.json').readAsStringSync(),
    ).take(1).toList();
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: ChoosePage(questions: qs))),
    );
    await t.tap(find.byKey(Key('ch-option-${qs[0].answerIndex}')));
    await t.pump();
    await t.tap(find.byKey(const Key('feedback-button')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('feedback-wrongAnswer')));
    await t.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    return fake;
  }

  testWidgets('选原因后发给服务端，成功才说已收到', (t) async {
    final fake = await pick(t, FeedbackResult.ok);
    final j = fake.submitted.single.toJson();
    expect(j['kind'], 'correction');
    expect(j['wrong_kind'], 'wrong_answer');
    expect(j['subject'], 'english');
    expect((j['target_id'] as String), isNotEmpty);
    expect(find.text('已收到，我们会在 48 小时内处理'), findsOneWidget);
  });

  testWidgets('服务端没收到时不说已收到', (t) async {
    await pick(t, FeedbackResult.failed);
    expect(find.text('没发出去，请稍后再试'), findsOneWidget);
    expect(find.text('已收到，我们会在 48 小时内处理'), findsNothing);
  });
}

class _MemStore implements FeedbackQueueStore {
  List<String> lines = [];
  @override
  Future<List<String>> read() async => List.of(lines);
  @override
  Future<void> write(List<String> l) async => lines = List.of(l);
}
