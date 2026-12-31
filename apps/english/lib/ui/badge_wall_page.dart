import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/badges.dart';

/// 英语徽章名称（WBS 14.3）。编码见 badges.dart。
const Map<String, String> englishBadgeNames = {
  badgeBossFirstTry: '一次通过 Boss',
  badgeRemedialComeback: '补一补逆袭',
  badgeStreak3Days: '连续三天',
};

/// 把已拥有的徽章编码转为共通 [BadgeView] 列表（顺序固定）。
List<BadgeView> englishBadgeViews(Set<String> owned) => [
  for (final e in englishBadgeNames.entries)
    BadgeView(id: e.key, name: e.value, unlocked: owned.contains(e.key)),
];

/// 新授予徽章的提示文案；没有新徽章返回 null。不含考试成绩或提分表述。
String? newBadgeMessage(Set<String> newlyGranted) {
  final names = [
    for (final e in englishBadgeNames.entries)
      if (newlyGranted.contains(e.key)) e.value,
  ];
  return names.isEmpty ? null : '获得新徽章：${names.join('、')}';
}

/// 英语徽章页：使用共通 BadgeWall、CoinCounter 与 RewardToast（S-23-d）。
/// 徽章只对应掌握表现，不可买、不随机（english-reward-design §2）。
/// [newlyGranted] 为本次刚授予的徽章编码，非空时显示一次提示条。
class BadgeWallPage extends StatefulWidget {
  const BadgeWallPage({
    super.key,
    required this.owned,
    this.coins = 0,
    this.newlyGranted = const {},
  });

  final Set<String> owned;
  final int coins;
  final Set<String> newlyGranted;

  @override
  State<BadgeWallPage> createState() => _BadgeWallPageState();
}

class _BadgeWallPageState extends State<BadgeWallPage> {
  bool _toastDone = false;

  @override
  Widget build(BuildContext context) {
    final message = newBadgeMessage(widget.newlyGranted);
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的徽章'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: CoinCounter(amount: widget.coins),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: BadgeWall(
              badges: englishBadgeViews(widget.owned),
              crossAxisCount: 3,
            ),
          ),
          if (message != null && !_toastDone)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: RewardToast(
                message: message,
                onDismissed: () => setState(() => _toastDone = true),
              ),
            ),
        ],
      ),
    );
  }
}
