import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/daily_task_card.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/daily_task/daily_task.dart';
import 'package:shared/progress/progress_store.dart';

DailyTaskOffer _offer(SubjectCode s, {int n = 4, int m = 5}) => DailyTaskOffer(
      subject: s,
      title: '今天学 ${s.wireName}',
      knowledgePointCount: n,
      estimatedMinutes: m,
      taskKey: '${s.wireName}-1',
    );

SubjectModule _mod(
  SubjectCode code, {
  Future<DailyTaskOffer?> Function(UserId, Stage?)? offer,
}) =>
    SubjectModule(
      code: code,
      displayName: code.wireName,
      dailyTaskOffer: offer,
    );

List<SubjectModule> _all({
  Set<SubjectCode> none = const {},
  Map<SubjectCode, Future<DailyTaskOffer?> Function(UserId, Stage?)> custom =
      const {},
}) =>
    [
      for (final c in SubjectCode.values)
        _mod(c,
            offer: none.contains(c)
                ? (_, _) async => null
                : custom[c] ?? (_, _) async => _offer(c)),
    ];

void main() {
  final user = UserId('u1');
  late DateTime now;
  late InMemoryProgressStorage store;

  DailyTaskController make(List<SubjectModule> mods,
          {Duration timeout = const Duration(seconds: 2)}) =>
      DailyTaskController(
        modules: mods,
        storage: store,
        now: () => now,
        offerTimeout: timeout,
      );

  setUp(() {
    now = DateTime(2026, 12, 18, 9);
    store = InMemoryProgressStorage();
  });

  test('未登录：显示登录提示', () async {
    final c = make(_all());
    await c.refresh(null, null);
    expect(c.view, DailyTaskView.loggedOut);
  });

  test('首次进入按英语开始；做完后记本机并显示今天完成了', () async {
    final c = make(_all());
    await c.refresh(user, Stage.primary);
    expect(c.view, DailyTaskView.hasTask);
    expect(c.offer!.subject, SubjectCode.english);
    await c.onGroupDone(DailyTaskResult(
        subject: SubjectCode.english,
        taskKey: 'english-1',
        learnedNames: ['a', 'b', 'c', 'd']));
    expect(c.view, DailyTaskView.done);
    expect(c.lastDone!.learnedNames, ['a', 'b', 'c']);
    // 重新进入当天仍显示完成。
    final c2 = make(_all());
    await c2.refresh(user, Stage.primary);
    expect(c2.view, DailyTaskView.done);
  });

  test('轮转：今天没做过且不是上次学科；隔天回到有任务，不清零不提示', () async {
    final c = make(_all());
    await c.refresh(user, Stage.primary);
    await c.onGroupDone(DailyTaskResult(
        subject: SubjectCode.english, taskKey: 'english-1', learnedNames: []));
    now = DateTime(2026, 12, 19, 9);
    final c2 = make(_all());
    await c2.refresh(user, Stage.primary);
    expect(c2.view, DailyTaskView.hasTask);
    expect(c2.offer!.subject, SubjectCode.math); // 英语是上次学科，跳到数学
  });

  test('再来一组优先同一学科', () async {
    final c = make(_all());
    await c.refresh(user, Stage.primary);
    await c.onGroupDone(DailyTaskResult(
        subject: SubjectCode.english, taskKey: 'english-1', learnedNames: ['x']));
    await c.another();
    expect(c.view, DailyTaskView.hasTask);
    expect(c.offer!.subject, SubjectCode.english);
  });

  test('换一科不限次数，全部换过后从头再来', () async {
    final c = make(_all());
    await c.refresh(user, Stage.primary);
    final seen = <SubjectCode>[c.offer!.subject];
    for (var i = 0; i < 7; i++) {
      await c.switchSubject();
      seen.add(c.offer!.subject);
    }
    expect(seen.take(5).toSet().length, 5);
    expect(seen[5], seen[0]);
  });

  test('没提供 dailyTaskOffer 的学科被跳过', () async {
    final mods = [
      _mod(SubjectCode.english),
      ..._all().skip(1),
    ];
    final c = make(mods);
    await c.refresh(user, null);
    expect(c.offer!.subject, SubjectCode.math);
  });

  test('超过 2 秒无返回按 null，改选下一科', () async {
    final hang = Completer<DailyTaskOffer?>();
    final c = make(
      _all(custom: {SubjectCode.english: (_, _) => hang.future}),
      timeout: const Duration(milliseconds: 50),
    );
    await c.refresh(user, null);
    expect(c.offer!.subject, SubjectCode.math);
  });

  test('范围不合法的任务被丢弃：小学 2 个知识点、时长 9 分钟', () async {
    final c = make(_all(custom: {
      SubjectCode.english: (_, _) async => _offer(SubjectCode.english, n: 2),
      SubjectCode.math: (_, _) async => _offer(SubjectCode.math, m: 9),
    }));
    await c.refresh(user, Stage.primary);
    expect(c.offer!.subject, SubjectCode.chinese);
  });

  test('五科都没有任务：隐藏任务卡', () async {
    final c = make(_all(none: SubjectCode.values.toSet()));
    await c.refresh(user, null);
    expect(c.view, DailyTaskView.hidden);
  });

  test('学科抛错按没有任务处理', () async {
    final c = make(_all(custom: {
      SubjectCode.english: (_, _) async => throw StateError('x'),
    }));
    await c.refresh(user, null);
    expect(c.offer!.subject, SubjectCode.math);
  });

  testWidgets('卡片：有任务一次点击开始；完成后显示学会的知识点且无连续天数', (tester) async {
    final c = make(_all());
    await c.refresh(user, Stage.primary);
    DailyTaskOffer? started;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DailyTaskCard(
            controller: c, onLogin: () {}, onStart: (o) => started = o),
      ),
    ));
    expect(find.text('约 5 分钟'), findsOneWidget);
    expect(find.text('换一科'), findsOneWidget);
    await tester.tap(find.byKey(const Key('daily-task-start')));
    expect(started!.subject, SubjectCode.english);

    await c.onGroupDone(DailyTaskResult(
        subject: SubjectCode.english,
        taskKey: 'english-1',
        learnedNames: ['apple', 'pear']));
    await tester.pump();
    expect(find.text('今天完成了'), findsOneWidget);
    expect(find.text('学会了：apple、pear'), findsOneWidget);
    expect(find.text('再来一组'), findsOneWidget);
    expect(find.textContaining('连续'), findsNothing);
  });

  testWidgets('卡片：未登录显示登录入口；隐藏时不占位', (tester) async {
    final c = make(_all());
    await c.refresh(null, null);
    var loginTapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DailyTaskCard(
            controller: c, onLogin: () => loginTapped = true, onStart: (_) {}),
      ),
    ));
    expect(find.text('登录后看到今天的小任务'), findsOneWidget);
    await tester.tap(find.byKey(const Key('daily-task-login')));
    expect(loginTapped, isTrue);

    final h = make(_all(none: SubjectCode.values.toSet()));
    await h.refresh(user, null);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DailyTaskCard(controller: h, onLogin: () {}, onStart: (_) {}),
      ),
    ));
    expect(find.byType(Card), findsNothing);
  });
}
