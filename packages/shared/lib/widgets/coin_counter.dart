import 'package:material_ui/material_ui.dart';

/// 积分（粟米）计数器。积分只能兑换学习或会员时长，不兑换现金（gamification.md 第 4 节，0004）。
/// 只接收数据，不调用接口。
class CoinCounter extends StatelessWidget {
  const CoinCounter({super.key, required this.amount})
    : assert(amount >= 0, '粟米不能为负数');

  /// 当前粟米数量。
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.stars, size: 20),
        const SizedBox(width: 4),
        Text('粟米 $amount'),
      ],
    );
  }
}
