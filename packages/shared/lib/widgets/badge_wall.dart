import 'package:material_ui/material_ui.dart';

/// 徽章墙中的一枚徽章。由共通徽章规则给出，组件只负责展示。
class BadgeView {
  const BadgeView({
    required this.id,
    required this.name,
    required this.unlocked,
  });

  /// 徽章编码，用于识别与测试。
  final String id;

  /// 展示名称。
  final String name;

  /// 是否已获得。未获得的徽章显示为灰色锁定状态。
  final bool unlocked;
}

/// 徽章墙。只接收数据，不调用接口。
class BadgeWall extends StatelessWidget {
  const BadgeWall({
    super.key,
    required this.badges,
    this.crossAxisCount = 4,
  }) : assert(crossAxisCount > 0);

  final List<BadgeView> badges;

  /// 每行徽章数。
  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.4);
    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: [
        for (final badge in badges)
          Semantics(
            container: true,
            excludeSemantics: true,
            label: badge.unlocked ? '已获得：${badge.name}' : '未获得：${badge.name}',
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  badge.unlocked ? Icons.emoji_events : Icons.lock_outline,
                  color: badge.unlocked ? theme.colorScheme.primary : muted,
                ),
                const SizedBox(height: 4),
                Text(
                  badge.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: badge.unlocked ? null : muted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
