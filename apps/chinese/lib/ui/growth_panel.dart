// CH-15-d：经验与掌握度展示。只接收数据，等级与经验由 ChineseMastery 计算，
// 展示用共通组件 LevelBadge、XpBar（0027 第 4 条）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/mastery.dart';

class GrowthPanel extends StatelessWidget {
  const GrowthPanel({
    super.key,
    required this.mastery,
    required this.totalXp,
    this.stars = const {},
  });

  final ChineseMastery mastery;
  final int totalXp;

  /// 知识点名称 -> 已得星级（0–3）。
  final Map<String, int> stars;

  String _starText(int n) => '★' * n + '☆' * (3 - n);

  @override
  Widget build(BuildContext context) {
    final lv = mastery.levelFor(totalXp);
    final th = mastery.levelThresholds;
    final next = mastery.xpToNextLevel(totalXp);
    // 满级：进度条显示满格。
    final base = th[lv - 1];
    final total = next == null ? 1 : th[lv] - base;
    final current = next == null ? 1 : totalXp - base;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            LevelBadge(level: lv),
            const SizedBox(width: 12),
            Expanded(
              child: XpBar(current: current, total: total),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          next == null ? '已满级' : '距下一级还差 $next 经验',
          style: const TextStyle(color: LxColors.text),
        ),
        const SizedBox(height: 12),
        for (final e in stars.entries)
          Text(
            '${e.key}  ${_starText(e.value.clamp(0, 3))}',
            style: const TextStyle(color: LxColors.text),
          ),
      ],
    );
  }
}
