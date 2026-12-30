import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  group('XpBar', () {
    testWidgets('shows current / total and fills by ratio', (tester) async {
      await tester.pumpWidget(_host(const XpBar(current: 30, total: 60)));
      expect(find.text('经验 30 / 60'), findsOneWidget);
      final indicator = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      expect(indicator.value, 0.5);
    });

    testWidgets('clamps progress to full when current exceeds total',
        (tester) async {
      await tester.pumpWidget(
          _host(const XpBar(current: 99, total: 60, label: '等级经验')));
      expect(find.text('等级经验 99 / 60'), findsOneWidget);
      final indicator = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      expect(indicator.value, 1.0);
    });

    test('rejects zero total and negative current', () {
      expect(() => XpBar(current: 0, total: 0), throwsAssertionError);
      expect(() => XpBar(current: -1, total: 10), throwsAssertionError);
    });
  });

  group('LevelBadge', () {
    testWidgets('shows Lv.N', (tester) async {
      await tester.pumpWidget(_host(const LevelBadge(level: 3)));
      expect(find.text('Lv.3'), findsOneWidget);
    });

    test('rejects level below 1', () {
      expect(() => LevelBadge(level: 0), throwsAssertionError);
    });
  });

  group('BadgeWall', () {
    testWidgets('shows every badge name and lock state', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_host(const BadgeWall(badges: [
        BadgeView(id: 'first', name: '第一课', unlocked: true),
        BadgeView(id: 'streak', name: '连续学习', unlocked: false),
      ])));
      expect(find.text('第一课'), findsOneWidget);
      expect(find.text('连续学习'), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(find.bySemanticsLabel('已获得：第一课'), findsOneWidget);
      expect(find.bySemanticsLabel('未获得：连续学习'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('CoinCounter', () {
    testWidgets('shows 粟米 amount', (tester) async {
      await tester.pumpWidget(_host(const CoinCounter(amount: 12)));
      expect(find.text('粟米 12'), findsOneWidget);
    });

    test('rejects negative amount', () {
      expect(() => CoinCounter(amount: -1), throwsAssertionError);
    });
  });

  group('RewardToast', () {
    testWidgets('shows message and calls onDismissed after duration',
        (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(_host(RewardToast(
        message: '获得 5 粟米',
        duration: const Duration(seconds: 2),
        onDismissed: () => dismissed++,
      )));
      expect(find.text('获得 5 粟米'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(dismissed, 0);

      await tester.pump(const Duration(seconds: 1));
      expect(dismissed, 1);

      // 淡出后不再接收点击
      await tester.pump(const Duration(milliseconds: 300));
      final ignore = tester.widget<IgnorePointer>(
        find.descendant(
            of: find.byType(RewardToast), matching: find.byType(IgnorePointer)),
      );
      expect(ignore.ignoring, isTrue);

      // 不重复回调
      await tester.pump(const Duration(seconds: 5));
      expect(dismissed, 1);
    });
  });

  group('S-23-c 边界与交互', () {
    testWidgets('XpBar 当前经验为 0 时进度为 0', (tester) async {
      await tester.pumpWidget(_host(const XpBar(current: 0, total: 10)));
      expect(find.text('经验 0 / 10'), findsOneWidget);
      final indicator = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      expect(indicator.value, 0.0);
    });

    testWidgets('BadgeWall 空列表不报错且无徽章图标', (tester) async {
      await tester.pumpWidget(_host(const SizedBox(
          width: 300, height: 100, child: BadgeWall(badges: []))));
      expect(find.byIcon(Icons.emoji_events), findsNothing);
      expect(find.byIcon(Icons.lock_outline), findsNothing);
    });

    test('BadgeWall 每行数必须大于 0', () {
      expect(() => BadgeWall(badges: const [], crossAxisCount: 0),
          throwsAssertionError);
    });

    testWidgets('CoinCounter 为 0 时显示 粟米 0', (tester) async {
      await tester.pumpWidget(_host(const CoinCounter(amount: 0)));
      expect(find.text('粟米 0'), findsOneWidget);
    });

    testWidgets('RewardToast 未设置回调时到时不报错', (tester) async {
      await tester.pumpWidget(_host(
          const RewardToast(message: '获得徽章', duration: Duration(seconds: 1))));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('RewardToast 到时前被移除不再回调', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(_host(RewardToast(
        message: '获得 5 粟米',
        duration: const Duration(seconds: 2),
        onDismissed: () => dismissed++,
      )));
      await tester.pumpWidget(_host(const SizedBox()));
      await tester.pump(const Duration(seconds: 5));
      expect(dismissed, 0);
    });
  });
}
