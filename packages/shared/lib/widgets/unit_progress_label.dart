import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';

/// 单元卡进度文字（S-76-k）：已学 N/共 M 课。
/// 0 课显示「还没开始」，全部学完显示「已学完」，不出现「落后」「未完成」。
/// 只接收数据，不调用接口；窄屏最多两行，不溢出。
String unitProgressText(int learned, int total) {
  if (total <= 0) return '还没开始';
  final done = learned.clamp(0, total);
  if (done <= 0) return '还没开始';
  if (done >= total) return '已学完';
  return '已学 $done/$total 课';
}

class UnitProgressLabel extends StatelessWidget {
  const UnitProgressLabel({
    super.key,
    required this.learned,
    required this.total,
    this.color = LxColors.textSecondary,
  });

  final int learned;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = unitProgressText(learned, total);
    return Semantics(
      label: '单元进度，$text',
      container: true,
      excludeSemantics: true,
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
