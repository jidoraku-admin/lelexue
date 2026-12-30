// CH-66-e：课站点「学、练、闯」三盏灯（设计见 docs/product/chinese-learn-first-design.md 第 4 节）。
// 灯只显示状态，不阻挡进入。CH-203：灯可点，点了进对应环节，未开放时给一行提示。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

/// 汉字工坊挑战关完成的步骤名（进度键 `lesson<N>.workshop`）。
const String chineseWorkshopStep = 'workshop';

/// 闯：本课对应的剧情章节读完（进度键 `lesson<N>.dare`）。只有挂了剧情的课才有「闯」。
const String chineseDareStep = 'dare';

class LessonLights extends StatelessWidget {
  const LessonLights({
    super.key,
    required this.learned,
    required this.practiced,
    required this.challenged,
    this.hasChallenge = true,
    this.onTap,
  });

  /// CH-203：点灯回调，参数为灯名「学」「练」「闯」；null 时灯只显示状态。
  final void Function(String lamp)? onTap;

  /// 学：学习关完成；练：六步任一步 ≥1★；闯：本课剧情读完（没有对应剧情的课不显示）。
  final bool learned;
  final bool practiced;
  final bool challenged;

  /// 本课有没有「闯」可玩；没有就不画这盏灯（不放永远锁着的灯）。
  final bool hasChallenge;

  @override
  Widget build(BuildContext context) {
    // 窄屏课卡里文字栏很窄：灯放不下一行就折行，不溢出。
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _lamp('学', learned),
        _lamp('练', practiced),
        if (hasChallenge) _lamp('闯', challenged),
      ],
    );
  }

  Widget _lamp(String label, bool on) {
    final lamp = Row(
      key: ValueKey('light-$label-${on ? 'on' : 'off'}'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          on ? Icons.lightbulb : Icons.lightbulb_outline,
          size: 18,
          color: on ? LxColors.sun : LxColors.starOff,
        ),
        const SizedBox(width: 2),
        Text(label, style: const TextStyle(fontSize: 13, color: LxColors.text)),
      ],
    );
    final tap = onTap;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: tap == null
          ? lamp
          : InkWell(
              key: ValueKey('lamp-tap-$label'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => tap(label),
              // 点击区 ≥ 44 高、44 宽（视觉不变，只加大可点范围）。
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Center(widthFactor: 1, child: lamp),
                ),
              ),
            ),
    );
  }
}
