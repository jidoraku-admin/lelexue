import 'package:material_ui/material_ui.dart';

/// 经验条。只接收数据，不调用接口（gamification.md 第 7 节，决定 0027 第 4 条）。
class XpBar extends StatelessWidget {
  const XpBar({
    super.key,
    required this.current,
    required this.total,
    this.label = '经验',
  })  : assert(total > 0, 'total 必须大于 0'),
        assert(current >= 0, 'current 不能为负数');

  /// 当前经验值。超过 total 时进度条按满格显示。
  final int current;

  /// 本级所需经验值。
  final int total;

  /// 标签文字，默认「经验」。
  final String label;

  @override
  Widget build(BuildContext context) {
    final ratio = (current / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label $current / $total'),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: ratio),
      ],
    );
  }
}
