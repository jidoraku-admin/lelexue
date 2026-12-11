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
    await tester.pumpWidget(const MaterialApp(
      home: BadgeWallPage(owned: {badgeBossFirstTry}, coins: 5),
    ));
    expect(find.byType(BadgeWall), findsOneWidget);
    expect(find.byType(CoinCounter), findsOneWidget);
    expect(find.text('一次通过 Boss'), findsOneWidget);
  });
}
