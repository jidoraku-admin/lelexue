import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/badges.dart';

/// 英语徽章名称（WBS 14.3）。编码见 badges.dart。
const Map<String, String> englishBadgeNames = {
  badgeBossFirstTry: '一次通过 Boss',
  badgeRemedialComeback: '补救逆袭',
  badgeStreak3Days: '连续三天',
};

/// 把已拥有的徽章编码转为共通 [BadgeView] 列表（顺序固定）。
List<BadgeView> englishBadgeViews(Set<String> owned) => [
      for (final e in englishBadgeNames.entries)
        BadgeView(id: e.key, name: e.value, unlocked: owned.contains(e.key)),
    ];

/// 英语徽章页：使用共通 BadgeWall 与 CoinCounter（S-23-d）。
/// 徽章只对应掌握表现，不可买、不随机（english-reward-design §2）。
class BadgeWallPage extends StatelessWidget {
  const BadgeWallPage({super.key, required this.owned, this.coins = 0});

  final Set<String> owned;
  final int coins;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的徽章'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: CoinCounter(amount: coins),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: BadgeWall(badges: englishBadgeViews(owned), crossAxisCount: 3),
      ),
    );
  }
}
