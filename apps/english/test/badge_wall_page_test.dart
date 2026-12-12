import 'package:lelexue_english/domain/badges.dart';
import 'package:lelexue_english/ui/badge_wall_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  test('徽章视图按拥有集合标记解锁', () {
    final v = englishBadgeViews({badgeStreak3Days});
    expect(v.length, 3);
    expect(v.where((b) => b.unlocked).map((b) => b.id), [badgeStreak3Days]);
  });

  testWidgets('徽章页使用 BadgeWall 与 CoinCounter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BadgeWallPage(owned: {badgeBossFirstTry}, coins: 5),
      ),
    );
    expect(find.byType(BadgeWall), findsOneWidget);
    expect(find.byType(CoinCounter), findsOneWidget);
    expect(find.text('一次通过 Boss'), findsOneWidget);
  });

  test('新徽章提示文案', () {
    expect(newBadgeMessage({}), isNull);
    expect(newBadgeMessage({badgeStreak3Days}), '获得新徽章：连续三天');
  });

  testWidgets('新授予徽章显示 RewardToast 并到时移除', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BadgeWallPage(
          owned: {badgeStreak3Days},
          newlyGranted: {badgeStreak3Days},
        ),
      ),
    );
    expect(find.byType(RewardToast), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(RewardToast), findsNothing);
  });

  testWidgets('没有新徽章时不显示 RewardToast', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: BadgeWallPage(owned: {badgeStreak3Days})),
    );
    expect(find.byType(RewardToast), findsNothing);
  });
}
