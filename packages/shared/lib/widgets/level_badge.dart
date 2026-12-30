import 'package:material_ui/material_ui.dart';

/// 等级徽标，显示「Lv.N」。只接收数据（决定 0027 第 4 条）。
class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.level})
    : assert(level >= 1, '等级从 1 开始');

  /// 等级数，从 1 开始。
  final int level;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Lv.$level',
        style: TextStyle(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
