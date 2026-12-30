import 'package:material_ui/material_ui.dart';

import '../progress/lesson_lamps.dart';
import '../progress/lesson_lamps.dart' as lesson_lamps;
import 'lx_ui.dart';

/// 课页顶部「学、练、闯」胶囊（五科共用）。
///
/// - 点当前这一项：不动。
/// - 锁住：提示还差什么（[lampLockHint]），不跳转；[unlockAll] 为真（构建带
///   `LELEXUE_UNLOCK_ALL=true`）时一律不上锁。
/// - 本课没有这一项（如没有闯关，学科声明 hasDare=false）：胶囊里整个不出现（不是灰色/锁住）。
/// - 能点：若 [isMidPlay] 为真，先弹「要离开吗」确认，确认后才 [onSelect]。
class LessonPhaseTabs extends StatelessWidget {
  const LessonPhaseTabs({
    super.key,
    required this.subject,
    required this.current,
    required this.states,
    required this.onSelect,
    this.isMidPlay,
    this.confirmLeave,
    this.extraLock,
    this.unlockAll = lessonUnlockAllBuild,
  });

  /// 学科自己的附加锁（如化学「集齐知识卡才开放闯」）：返回非空文案＝锁住并提示。
  /// [unlockAll] 为真时不查。
  final String? Function(LessonLampSlot slot)? extraLock;

  final String subject;

  /// 当前环节 0＝学、1＝练、2＝闯。
  final int current;

  /// 本课三盏灯的判定（来自 [judgeLessonLamps]）。
  final LessonLampState states;

  /// 确认可以切换后的跳转；各科自己决定怎么去（路由切换）。
  final ValueChanged<LessonLampSlot> onSelect;

  /// 是否玩到一半；为真时切换前先确认。
  final bool Function()? isMidPlay;

  /// 离开确认；null 用默认对话框。返回 true 才离开。
  final Future<bool> Function(BuildContext context)? confirmLeave;

  final bool unlockAll;

  /// 构建时 `--dart-define=LELEXUE_UNLOCK_ALL=true`。
  static const lessonUnlockAllBuild = lesson_lamps.lessonUnlockAllBuild;

  /// 提示文案；null 表示可以去。
  static String? lockText(
    LessonLampState s,
    LessonLampSlot slot, {
    bool unlockAll = false,
  }) {
    if (!s.applicableFor(slot)) {
      return '这一课暂时没有${LessonScaffold.phases[slot.index]}';
    }
    return lampLockHint(s, tapping: slot, unlockAll: unlockAll);
  }

  String? _lockOf(LessonLampSlot slot) {
    final base = lockText(states, slot, unlockAll: unlockAll);
    if (base != null || unlockAll) return base;
    return extraLock?.call(slot);
  }

  Set<int> get _locked => {
    for (final slot in LessonLampSlot.values)
      if (_lockOf(slot) != null) slot.index,
  };

  static Future<bool> defaultConfirm(BuildContext context) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('lesson-leave-dialog'),
        title: const Text('要离开吗？'),
        content: const Text('现在离开，这一关的进度不会保存。'),
        actions: [
          TextButton(
            key: const Key('lesson-leave-stay'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('继续玩'),
          ),
          TextButton(
            key: const Key('lesson-leave-ok'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('离开'),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  Future<void> _tap(BuildContext context, int i) async {
    if (i == current) return;
    final slot = LessonLampSlot.values[i];
    final hint = _lockOf(slot);
    if (hint != null) {
      final m = ScaffoldMessenger.maybeOf(context);
      m?.hideCurrentSnackBar();
      m?.showSnackBar(
        SnackBar(
          key: const Key('lesson-phase-hint'),
          content: Text(hint),
          duration: const Duration(milliseconds: 3000),
        ),
      );
      return;
    }
    if (isMidPlay?.call() ?? false) {
      final ok = await (confirmLeave ?? defaultConfirm)(context);
      if (!ok || !context.mounted) return;
    }
    onSelect(slot);
  }

  @override
  Widget build(BuildContext context) => LessonPhaseStrip(
    subject: subject,
    phase: current,
    lockedSlots: _locked,
    hiddenSlots: states.hiddenSlots,
    unlockAll: unlockAll,
    onSelect: (i) => _tap(context, i),
  );
}

/// 一节课的「环节切换」登记（课页登记，课内各玩法页的 [LessonScaffold] 读取）。
///
/// 课页（或课列表）在显示期间 [install]，离开时 [remove]。登记后，该课下所有
/// 玩法页顶部的学练闯胶囊自动变成可点的 [LessonPhaseTabs]，各科玩法页无需改动。
class LessonPhaseNav {
  LessonPhaseNav({
    required this.states,
    required this.open,
    this.unlockAll = LessonPhaseTabs.lessonUnlockAllBuild,
    this.route,
    this.enabled,
    this.extraLock,
  });

  /// 学科自己的附加锁，见 [LessonPhaseTabs.extraLock]。
  final String? Function(LessonLampSlot slot)? extraLock;

  /// 现在是否在某一节课里；返回 false 时本登记不生效（如科目入口里没点开课时）。null＝一直生效。
  final bool Function()? enabled;

  /// 当前这一课的三灯判定。
  final LessonLampState Function() states;

  /// 回到课页后打开目标环节（无参：此时课页已在最上层）。
  final void Function(LessonLampSlot slot) open;

  final bool unlockAll;

  /// 课页所在路由；切换时先退回到它。null 则只退一层。
  final Route<dynamic>? route;

  static final List<LessonPhaseNav> _stack = [];

  /// 当前生效的登记（最后一个）。
  static LessonPhaseNav? get active {
    for (final n in _stack.reversed) {
      if (n.enabled?.call() ?? true) return n;
    }
    return null;
  }

  static void install(LessonPhaseNav nav) => _stack.add(nav);

  static void remove(LessonPhaseNav nav) => _stack.remove(nav);

  /// 测试用。
  static void reset() => _stack.clear();

  /// 切换：退回课页，再打开目标环节。
  void select(BuildContext context, LessonLampSlot slot) {
    final nav = Navigator.of(context);
    if (route != null) {
      nav.popUntil((r) => r == route || r.isFirst);
    } else {
      nav.pop();
    }
    Future<void>.microtask(() => open(slot));
  }
}
