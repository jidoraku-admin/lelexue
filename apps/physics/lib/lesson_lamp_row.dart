// 课卡上的「学、练、闯」三盏灯（共用 LessonCard 的 bottom 槽）：每盏灯都能点，
// 点了用一句话说明「为什么亮 / 为什么没亮、还差什么」，不再点了没反应（尤其「闯」）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/widgets/widgets.dart';

import 'physics_toast.dart';

class PhysicsLampRow extends StatelessWidget {
  const PhysicsLampRow({
    super.key,
    required this.state,
    required this.keyPrefix,
    this.unlockAll = false,
  });

  final LessonLampState state;

  /// 每盏灯的 Key 前缀，如 `lamp-1-2`，最终为 `lamp-1-2-learn` 等。
  final String keyPrefix;
  final bool unlockAll;

  String _reason(LessonLampSlot slot) {
    switch (slot) {
      case LessonLampSlot.learn:
        return state.learn
            ? '「学」灯亮着：这一课已经学完啦。'
            : '点「开始学习」把这一课学完，「学」灯就亮。';
      case LessonLampSlot.practice:
        return state.practice
            ? '「练」灯亮着：本课的练习已经做完。'
            : (lampLockHint(
                    state,
                    tapping: slot,
                    unlockAll: unlockAll,
                  ) ??
                  '做完「练习与闯关」里的练习，「练」灯就亮。');
      case LessonLampSlot.dare:
        return state.dare
            ? '「闯」灯亮着：本课的闯关已经通过。'
            : (lampLockHint(
                    state,
                    tapping: slot,
                    unlockAll: unlockAll,
                  ) ??
                  '通过「练习与闯关」里的闯关，「闯」灯就亮。');
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget lamp(LessonLampSlot slot, String name, bool on) => Semantics(
      button: true,
      label: '$name灯，${on ? '已亮' : '未亮'}，点一下看原因',
      excludeSemantics: true,
      child: InkWell(
        key: Key('$keyPrefix-${slot.name}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          final messenger = ScaffoldMessenger.maybeOf(context);
          messenger?.hideCurrentSnackBar();
          messenger?.showSnackBar(
            physicsToast(_reason(slot), key: Key('$keyPrefix-${slot.name}-toast')),
          );
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  on ? Icons.lightbulb : Icons.lightbulb_outline,
                  size: 20,
                  color: on ? LxColors.sun : LxColors.starOff,
                ),
                const SizedBox(width: 3),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    color: LxColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.applicableFor(LessonLampSlot.learn))
          lamp(LessonLampSlot.learn, '学', state.learn),
        if (state.applicableFor(LessonLampSlot.practice))
          lamp(LessonLampSlot.practice, '练', state.practice),
        if (state.applicableFor(LessonLampSlot.dare))
          lamp(LessonLampSlot.dare, '闯', state.dare),
      ],
    );
  }
}
