import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/main.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/ui_kit.dart';

Widget _wrap(Widget child) =>
    MaterialApp(theme: UiTokens.theme(), home: Scaffold(body: child));

void main() {
  testWidgets('待接入页：一句话＋回首页，无技术字样', (tester) async {
    var home = 0;
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: ComingSoonView(title: '物理', onHome: () => home++),
    ));
    expect(find.textContaining('待接入'), findsNothing);
    await tester.tap(find.byKey(const Key('coming-soon-home')));
    expect(home, 1);
  });

  test('主题令牌：正文 ≥16、按钮 ≥18、标题 ≥22、触控 ≥48', () {
    final t = UiTokens.theme();
    expect(t.textTheme.bodyMedium!.fontSize, greaterThanOrEqualTo(16));
    expect(t.textTheme.labelLarge!.fontSize, greaterThanOrEqualTo(18));
    expect(t.textTheme.titleLarge!.fontSize, greaterThanOrEqualTo(22));
    final size = t.filledButtonTheme.style!.minimumSize!.resolve({})!;
    expect(size.height, 56);
    expect(t.iconButtonTheme.style!.minimumSize!.resolve({})!.width, 48);
    expect(UiTokens.maxTransition.inMilliseconds, lessThanOrEqualTo(300));
  });

  test('列数：窄屏 2 列，宽屏 3 列', () {
    expect(UiTokens.gridColumns(400), 2);
    expect(UiTokens.gridColumns(719), 2);
    expect(UiTokens.gridColumns(720), 3);
    expect(UiTokens.gridColumns(1200), 3);
  });

  for (final size in [const Size(400, 800), const Size(1000, 800)]) {
    testWidgets('学科卡在 ${size.width} 宽下不溢出、整卡可点、无「进入学习」',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      var tapped = 0;
      await tester.pumpWidget(_wrap(GridView.count(
        crossAxisCount: UiTokens.gridColumns(size.width),
        childAspectRatio: 1.3,
        children: [
          for (final n in ['英语', '数学', '语文', '物理', '化学'])
            SubjectCard(
                name: n,
                icon: Icons.school,
                color: Colors.indigo,
                showDot: n == '英语',
                onTap: () => tapped++),
        ],
      )));
      expect(tester.takeException(), isNull);
      expect(find.text('进入学习'), findsNothing);
      expect(find.byKey(const ValueKey('subject-dot')), findsOneWidget);
      await tester.tap(find.text('数学'));
      expect(tapped, 1);
    });
  }

  for (final entry in {400.0: 2, 1000.0: 3}.entries) {
    testWidgets('真实首页在 ${entry.key} 宽：五科 ${entry.value} 列、不溢出、无第二个主按钮',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(entry.key, 1200));
      await tester.pumpWidget(HubApp(auth: AuthController(_NoopAuthClient())));
      expect(tester.takeException(), isNull);
      // 首页学科卡不再用 GridView：按第一行卡片数判断列数（同一 y 坐标的卡数）。
      final tops = [
        for (final e in find.byType(SubjectGradientCard).evaluate())
          tester.getTopLeft(find.byWidget(e.widget)).dy
      ];
      expect(tops.where((y) => y == tops.first).length, entry.value);
      for (final n in ['英语', '数学', '语文', '物理', '化学']) {
        expect(find.text(n), findsOneWidget);
      }
      expect(find.text('进入学习'), findsNothing);
      expect(find.byType(FilledButton).evaluate().length, lessThanOrEqualTo(1));
    });
  }

  testWidgets('任务卡三种状态，各只有一个主按钮', (tester) async {
    for (final (state, button, heading) in [
      (TaskCardState.available, '开始', '约 5 分钟'),
      (TaskCardState.done, '再来一组', '今天完成了'),
      (TaskCardState.signedOut, '登录', '登录后开始今天的小任务'),
    ]) {
      await tester.pumpWidget(_wrap(
          TaskCard(state: state, title: '今天的小任务', onPressed: () {})));
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.text(button), findsOneWidget);
      expect(find.text(heading), findsOneWidget);
      expect(tester.getSize(find.byType(FilledButton)).height,
          UiTokens.primaryButtonHeight);
    }
  });

  testWidgets('结算页框架：肯定话、最多 3 个知识点、两个按钮、无失败字样',
      (tester) async {
    var primary = 0, growth = 0;
    await tester.pumpWidget(_wrap(SingleChildScrollView(
      child: SettlementFrame(
        learnedNames: const ['a', 'b', 'c', 'd', 'e'],
        principle: '先看单位',
        rewardLine: '经验 +10',
        onPrimary: () => primary++,
        onGrowth: () => growth++,
      ),
    )));
    expect(find.text('这组你学会了 5 个'), findsOneWidget);
    expect(find.byType(Chip), findsNWidgets(4)); // 3 个 + 「还有 2 个」
    expect(find.text('还有 2 个'), findsOneWidget);
    expect(find.textContaining('失败'), findsNothing);
    expect(find.textContaining('连续'), findsNothing);
    await tester.tap(find.text('再来一组'));
    await tester.tap(find.text('看看成长'));
    expect(primary, 1);
    expect(growth, 1);
  });

  testWidgets('结算页无新增：你又练了一遍', (tester) async {
    await tester.pumpWidget(_wrap(SettlementFrame(
        learnedNames: const [], onPrimary: () {}, onGrowth: () {})));
    expect(find.text('你又练了一遍'), findsOneWidget);
    expect(find.byType(Chip), findsNothing);
  });

  testWidgets('进度条显示第 N / M 步，越界取边', (tester) async {
    await tester.pumpWidget(_wrap(const StepProgressBar(step: 9, total: 5)));
    expect(find.text('第 5 / 5 步'), findsOneWidget);
  });

  testWidgets('过渡时长：默认上限 300ms，系统减少动效时为 0', (tester) async {
    late Duration normal, reduced;
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(),
      child: Builder(builder: (c) {
        normal = UiTokens.transition(c, const Duration(seconds: 1));
        return MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(builder: (c2) {
            reduced = UiTokens.transition(c2);
            return const SizedBox();
          }),
        );
      }),
    ));
    expect(normal, UiTokens.maxTransition);
    expect(reduced, Duration.zero);
    expect(UiTokens.tapFeedback.inMilliseconds, lessThanOrEqualTo(150));
  });

  testWidgets('主/次按钮：整行宽、高 56、字号 ≥ 18，次按钮为描边', (tester) async {
    await tester.pumpWidget(_wrap(Column(children: [
      PrimaryActionButton(label: '开始', onPressed: () {}),
      SecondaryActionButton(label: '看看成长', onPressed: () {}),
    ])));
    final fullWidth = tester.getSize(find.byType(Column).first).width;
    for (final f in [
      find.byType(PrimaryActionButton),
      find.byType(SecondaryActionButton)
    ]) {
      final size = tester.getSize(f);
      expect(size.height, 56);
      expect(size.width, fullWidth);
    }
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(UiTokens.buttonFont, greaterThanOrEqualTo(18));
  });

  testWidgets('学科顶栏：左返回右回首页，触控 ≥ 48，无确认弹窗', (tester) async {
    var back = 0, home = 0;
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: Scaffold(
        appBar: SubjectTopBar(
            title: '数学', onBack: () => back++, onHome: () => home++),
      ),
    ));
    final b = tester.getRect(find.byKey(const Key('top-bar-back')));
    final h = tester.getRect(find.byKey(const Key('top-bar-home')));
    expect(b.left, lessThan(h.left));
    expect(b.width, greaterThanOrEqualTo(48));
    expect(b.height, greaterThanOrEqualTo(48));
    expect(h.width, greaterThanOrEqualTo(48));
    await tester.tap(find.byKey(const Key('top-bar-back')));
    await tester.tap(find.byKey(const Key('top-bar-home')));
    await tester.pump();
    expect(back, 1);
    expect(home, 1);
    expect(find.byType(AlertDialog), findsNothing);
  });
}

class _NoopAuthClient implements AuthClient {
  @override
  Future<AuthSession> refresh(String sessionToken) async =>
      throw const AuthException('invalid_session');

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> logout(String sessionToken) async {}
}
