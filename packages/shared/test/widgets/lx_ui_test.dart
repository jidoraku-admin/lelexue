import 'package:flutter_test/flutter_test.dart';
import 'package:shared/feedback/feedback.dart' as fb;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: UiTokens.theme(),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  testWidgets('全局主题下裸 FilledButton 底色字色显式且对比度 ≥ 4.5:1（S-73-c ③）',
      (tester) async {
    await tester.pumpWidget(_wrap(
      FilledButton(onPressed: () {}, child: const Text('检查')),
    ));
    final style = UiTokens.theme().filledButtonTheme.style!;
    final bg = style.backgroundColor!.resolve(<WidgetState>{})!;
    final fg = style.foregroundColor!.resolve(<WidgetState>{})!;
    expect(bg, isNot(fg));
    expect(_ratio(bg, fg), greaterThanOrEqualTo(4.5));
    expect(find.text('检查'), findsOneWidget);
  });

  test('UiTokens.theme() 返回 v2：背景冷浅底', () {
    expect(UiTokens.theme().scaffoldBackgroundColor, LxColors.background);
    expect(UiTokens.background, const Color(0xFFF4F7FF));
  });

  test('渐变上白字对比度 ≥ 3:1，正文与次要文字 ≥ 4.5:1', () {
    for (final e in LxColors.subjectGradients.entries) {
      for (final c in e.value) {
        expect(_ratio(Colors.white, c), greaterThanOrEqualTo(3.0),
            reason: e.key);
      }
    }
    expect(_ratio(Colors.white, LxColors.brandEnd), greaterThanOrEqualTo(3.0));
    expect(_ratio(LxColors.text, LxColors.background),
        greaterThanOrEqualTo(4.5));
    expect(_ratio(LxColors.textSecondary, LxColors.background),
        greaterThanOrEqualTo(4.5));
  });

  testWidgets('LxButton：点按回调、禁用不回调、三种变体', (tester) async {
    var n = 0;
    await tester.pumpWidget(_wrap(Column(children: [
      LxButton.primary(label: '开始', onPressed: () => n++),
      LxButton.secondary(label: '再看看', onPressed: () => n += 10),
      LxButton.subject('math', label: '继续', onPressed: () => n += 100),
      const LxButton.primary(label: '禁用', onPressed: null),
    ])));
    await tester.tap(find.text('开始'));
    await tester.tap(find.text('再看看'));
    await tester.tap(find.text('继续'));
    await tester.tap(find.text('禁用'));
    await tester.pump();
    expect(n, 111);
  });

  testWidgets('LxButton 按下下沉 2 像素（底边 4→2）', (tester) async {
    await tester
        .pumpWidget(_wrap(LxButton.primary(label: '开始', onPressed: () {})));
    final up = tester.getTopLeft(find.text('开始')).dy;
    final g = await tester.startGesture(tester.getCenter(find.text('开始')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    final down = tester.getTopLeft(find.text('开始')).dy;
    await g.up();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));
    expect(down - up, closeTo(2, 0.5));
    expect(tester.getTopLeft(find.text('开始')).dy, closeTo(up, 0.5));
  });

  testWidgets('LxCard 点按与 LxIconButton', (tester) async {
    var c = 0;
    var i = 0;
    await tester.pumpWidget(_wrap(Column(children: [
      LxCard(onTap: () => c++, child: const Text('卡')),
      LxIconButton(icon: Icons.person, tooltip: '我', onPressed: () => i++),
    ])));
    await tester.tap(find.text('卡'));
    await tester.tap(find.byIcon(Icons.person));
    expect(c, 1);
    expect(i, 1);
  });

  testWidgets('SubjectGradientCard：进度文字与无进度「还没开始」', (tester) async {
    await tester.pumpWidget(_wrap(Column(children: [
      SubjectGradientCard(
          subject: 'english',
          name: '英语',
          subtitle: 'Unit 3',
          learned: 3,
          total: 12,
          onTap: () {}),
      SubjectGradientCard(subject: 'math', name: '数学', onTap: () {}),
    ])));
    expect(find.text('已完成 3 / 12 课'), findsOneWidget);
    expect(find.text('还没开始'), findsOneWidget);
    expect(find.textContaining('落后'), findsNothing);
  });

  testWidgets('SubjectBanner：继续与选册回调', (tester) async {
    var a = 0;
    var b = 0;
    await tester.pumpWidget(_wrap(SubjectBanner(
      subject: 'chinese',
      unitTitle: '第一单元',
      textbookLabel: '统编版 · 三年级上册',
      lastLearned: '第 2 课',
      onPickTextbook: () => a++,
      onContinue: () => b++,
    )));
    expect(find.text('上次学到：第 2 课'), findsOneWidget);
    await tester.tap(find.textContaining('统编版'));
    await tester.tap(find.text('继续学习'));
    expect([a, b], [1, 1]);
  });

  testWidgets('UnitTile：状态标签、锁定不可点', (tester) async {
    var n = 0;
    await tester.pumpWidget(_wrap(Column(children: [
      UnitTile(
          subject: 'physics',
          title: '第一章',
          lessonCount: 4,
          status: UnitStatus.inProgress,
          stars: 2,
          current: true,
          lights: const [true, false, false],
          onTap: () => n++),
      UnitTile(
          subject: 'physics',
          title: '第二章',
          status: UnitStatus.locked,
          onTap: () => n += 10),
    ])));
    expect(find.text('4 课'), findsOneWidget);
    expect(find.text('进行中'), findsOneWidget); // 状态只写一处（右侧标签）
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    await tester.tap(find.text('第一章'));
    await tester.tap(find.text('第二章'));
    expect(n, 1);
  });

  testWidgets('LessonScaffold：分段条、进度、反馈、关闭', (tester) async {
    var closed = 0;
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
        subject: 'math',
        title: '加法',
        phase: 1,
        step: 2,
        total: 5,
        onClose: () => closed++,
        body: const Text('题干'),
        feedback: const FeedbackSheet.correct(message: '很好'),
      ),
    ));
    expect(find.text('加法'), findsOneWidget);
    expect(find.text('第 2 / 5 题'), findsOneWidget);
    expect(find.text('题干'), findsOneWidget);
    expect(find.text('✓ 答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-close')));
    expect(closed, 1);
  });

  testWidgets('LessonScaffold：顶栏报告问题入口不挡题干，点开带游戏位置', (tester) async {
    final client = fb.FakeFeedbackClient();
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
        subject: 'math',
        title: '加法',
        onClose: () {},
        body: const Text('题干', key: Key('stem')),
        report: fb.FeedbackButton(
          role: fb.FeedbackRole.student,
          client: client,
          contextBuilder: () => fb.FeedbackContext(
            subject: 'math',
            targetKind: fb.FeedbackTargetKind.game,
            targetId: 'match-1',
            sceneId: 'q1',
          ),
        ),
      ),
    ));
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('stem')), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('feedbackButton'))).bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(const Key('stem'))).top),
    );
    await tester.tap(find.byKey(const Key('feedbackButton')));
    await tester.pumpAndSettle();
    expect(find.byType(fb.FeedbackSheet), findsOneWidget);
  });

  testWidgets('LessonScaffold：吉祥物游标静态且随进度定位', (tester) async {
    Future<double> cursorLeft(int step) async {
      await tester.pumpWidget(MaterialApp(
        theme: UiTokens.theme(),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LessonScaffold(
            subject: 'math',
            title: '加法',
            step: step,
            total: 4,
            onClose: () {},
            body: const Text('题干'),
          ),
        ),
      ));
      await tester.pump();
      return tester.getTopLeft(find.byKey(const Key('lesson-cursor'))).dx;
    }

    final a = await cursorLeft(1);
    final b = await cursorLeft(3);
    expect(b, greaterThan(a));
    // 静态：再推进时间位置不变，无动画帧待处理。
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getTopLeft(find.byKey(const Key('lesson-cursor'))).dx, b);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('LessonProgressBar：缺图回退圆点', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: const Scaffold(
          body: Center(
              child: SizedBox(
                  width: 300,
                  child: LessonProgressBar(subject: 'math', ratio: 0.5)))),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson-cursor')), findsOneWidget);
  });

  testWidgets('ChoiceTile 与 FeedbackSheet.explain：不出红叉', (tester) async {
    var n = 0;
    var k = 0;
    await tester.pumpWidget(_wrap(Column(children: [
      ChoiceTile(
          subject: 'english',
          label: 'apple',
          state: ChoiceState.selected,
          onTap: () => n++),
      FeedbackSheet.explain(message: '再想想', onContinue: () => k++),
    ])));
    await tester.tap(find.text('apple'));
    await tester.tap(find.text('我知道了'));
    expect([n, k], [1, 1]);
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets('ResultScaffold：接口同 SettlementFrame，最多 3 个知识点', (tester) async {
    var p = 0;
    var g = 0;
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: Scaffold(
        body: ResultScaffold(
          learnedNames: const ['a', 'b', 'c', 'd'],
          principle: '先想后做',
          onPrimary: () => p++,
          onGrowth: () => g++,
        ),
      ),
    ));
    expect(find.text('这组你学会了 4 个'), findsOneWidget);
    expect(find.text('还有 1 个'), findsOneWidget);
    expect(find.text('d'), findsNothing);
    expect(find.textContaining('连续'), findsNothing);
    await tester.tap(find.text('再来一组'));
    await tester.tap(find.text('看看成长'));
    expect([p, g], [1, 1]);
  });

  testWidgets('LxEmptyState、LxSkeleton（1 秒后才显示）、LxTextField', (tester) async {
    final ctl = TextEditingController();
    var a = 0;
    await tester.pumpWidget(_wrap(Column(children: [
      LxEmptyState(message: '这里还没有内容', actionLabel: '回首页', onAction: () => a++),
      const LxSkeleton(),
      LxTextField(
          controller: ctl, hint: '手机号', icon: Icons.phone, errorText: '号码不对'),
    ])));
    await tester.tap(find.text('回首页'));
    expect(a, 1);
    expect(find.text('号码不对'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123');
    expect(ctl.text, '123');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  });

  testWidgets('窄屏 390 不溢出（组合页）', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_wrap(Column(children: [
      SubjectGradientCard(
          subject: 'chemistry',
          name: '化学',
          subtitle: '九年级上册 · 第一单元走进化学世界',
          learned: 1,
          total: 5,
          onTap: () {}),
      UnitTile(
          subject: 'chemistry',
          title: '一个很长很长很长很长很长很长很长的单元名称',
          lessonCount: 5,
          stars: 3,
          lights: const [true, true, true],
          status: UnitStatus.done,
          onTap: () {}),
      LxButton.primary(label: '开始', onPressed: () {}),
    ])));
    expect(tester.takeException(), isNull);
  });
}
