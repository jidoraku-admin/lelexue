import 'package:material_ui/material_ui.dart';

import 'lx_ui.dart';

/// 整体 UI 视觉令牌与通用组件（S-52-b，依据 docs/architecture/shared/ui-layout-visual.md）。
/// 只负责外观；不计算经验、星级、解锁，不调用接口。
class UiTokens {
  const UiTokens._();

  /// 背景：浅暖白，非纯白（§2）。
  static const Color background = LxColors.background;
  static const double cardRadius = 16;
  static const double buttonRadius = 28;
  static const double pagePadding = 16;
  static const double wideBreakpoint = 720;
  static const double maxContentWidth = 960;

  /// 宽屏（≥1000）版心。
  static const double desktopBreakpoint = 1000;
  static const double desktopMaxContentWidth = 1200;

  /// 超宽屏（≥1600）：版心 1580，文字 ×1.15（同 LxTheme.ultra*）。
  static const double ultraBreakpoint = LxTheme.ultraBreakpoint;
  static const double ultraMaxContentWidth = LxTheme.ultraMaxContentWidth;
  static const double minTouch = 48;
  static const double primaryButtonHeight = 56;
  static const double bodyFont = 16;
  static const double buttonFont = 18;
  static const double progressHeight = 8;

  /// 学科色（§2）：只用于图标底、卡片边条、进度条。
  static final Map<String, Color> subjectColors = {
    for (final k in LxColors.subjectGradients.keys) k: LxColors.subjectColor(k),
  };

  /// 宽屏（≥720）3 列，窄屏 2 列（§3）。
  static int gridColumns(double width) => width >= wideBreakpoint ? 3 : 2;

  static const double titleFont = 22;

  /// 过渡时长上限 300ms（§2）。
  static const Duration maxTransition = Duration(milliseconds: 300);

  /// 点按缩放反馈时长上限 150ms（§5）。
  static const Duration tapFeedback = Duration(milliseconds: 150);

  /// 读取系统「减少动效」：开启则无过渡，否则取 [normal]（上限 300ms，§2）。
  static Duration transition(BuildContext context,
      [Duration normal = maxTransition]) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return Duration.zero;
    }
    return normal > maxTransition ? maxTransition : normal;
  }

  /// 视觉 v2 主题（S-58-b）：旧调用不改即生效。
  static ThemeData theme() => LxTheme.theme();
}

/// 页面内容居中限宽 960（§2）；宽屏 ≥1000 为 1200，≥1600 为 1580 且文字 ×1.15。
class UiContentFrame extends StatelessWidget {
  const UiContentFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: LxTheme.contentWidthFor(MediaQuery.sizeOf(context).width,
                  narrow: UiTokens.maxContentWidth)),
          child: LxTheme.ultraScaled(context, child),
        ),
      );
}

/// 主按钮：整行宽、高 56、文字 ≥ 18；同屏最多一个（§5）。
class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final wide =
        MediaQuery.sizeOf(context).width >= UiTokens.desktopBreakpoint;
    final btn = SizedBox(
        width: double.infinity,
        height: UiTokens.primaryButtonHeight,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: color,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(UiTokens.buttonRadius),
            ),
            textStyle: const TextStyle(fontSize: UiTokens.buttonFont),
          ),
          child: Text(label),
        ),
      );
    if (!wide) return btn;
    return Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: LxTheme.wideButtonMaxWidth),
        child: btn,
      ),
    );
  }
}

/// 次按钮：描边样式，不与主按钮同色填充（§5）。
class SecondaryActionButton extends StatelessWidget {
  const SecondaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: UiTokens.primaryButtonHeight,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(UiTokens.buttonRadius),
            ),
            textStyle: const TextStyle(fontSize: UiTokens.buttonFont),
          ),
          child: Text(label),
        ),
      );
}

/// 学科卡：图标＋科名，整卡可点，可选静态角标圆点（§3、§5）。
class SubjectCard extends StatelessWidget {
  const SubjectCard({
    super.key,
    required this.name,
    required this.icon,
    required this.color,
    required this.onTap,
    this.showDot = false,
  });

  final String name;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  /// 有今日任务的小圆点：静态、不闪烁、不带数字。
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UiTokens.cardRadius),
        side: BorderSide(color: color.withValues(alpha: 0.4), width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(icon, color: color, size: 34),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontSize: 22, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            if (showDot)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  key: const ValueKey('subject-dot'),
                  width: 12,
                  height: 12,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 任务卡三种状态（§3、§5）。
enum TaskCardState { available, done, signedOut }

/// 今日小任务卡：图标＋任务名＋「约 5 分钟」＋一个主按钮。
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.state,
    required this.title,
    required this.onPressed,
    this.color,
    this.minutes = 5,
    this.headingKey,
    this.buttonKey,
    this.extra,
  });

  final TaskCardState state;
  final String title;
  final VoidCallback? onPressed;
  final Color? color;

  /// 「约 N 分钟」（仅有任务时显示）。
  final int minutes;

  /// 标题与主按钮的 key（供调用方测试定位）。
  final Key? headingKey;
  final Key? buttonKey;

  /// 标题下方的补充内容（如「学会了」「换一科」次要操作），不是第二个主按钮。
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    final (heading, button) = switch (state) {
      TaskCardState.available => (title, '开始'),
      TaskCardState.done => ('今天完成了', '再来一组'),
      TaskCardState.signedOut => ('登录后开始今天的小任务', '登录'),
    };
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UiTokens.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(UiTokens.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: c.withValues(alpha: 0.15),
                  child: Icon(
                    state == TaskCardState.done
                        ? Icons.emoji_events
                        : Icons.flag,
                    color: c,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(heading,
                          key: headingKey,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontSize: 22)),
                      if (state == TaskCardState.available)
                        Text('约 $minutes 分钟',
                            style:
                                const TextStyle(fontSize: UiTokens.bodyFont)),
                      if (extra != null) extra!,
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PrimaryActionButton(
                key: buttonKey,
                label: button,
                onPressed: onPressed,
                color: color),
          ],
        ),
      ),
    );
  }
}

/// 课内进度条：学科色、高 8、圆角，旁标「第 N / M 步」；不显示倒计时（§4、§5）。
class StepProgressBar extends StatelessWidget {
  const StepProgressBar({
    super.key,
    required this.step,
    required this.total,
    this.color,
  }) : assert(total > 0);

  final int step;
  final int total;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shown = step.clamp(0, total);
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(UiTokens.progressHeight),
            child: LinearProgressIndicator(
              value: shown / total,
              minHeight: UiTokens.progressHeight,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('第 $shown / $total 步',
            style: const TextStyle(fontSize: UiTokens.bodyFont)),
      ],
    );
  }
}

/// 结算页框架（§6）：肯定话、学会的知识点、道理、奖励小标、两个按钮。
/// 知识点最多显示 3 个，其余折叠为「还有 N 个」；不含连续天数、排名、失败字样。
class SettlementFrame extends StatelessWidget {
  const SettlementFrame({
    super.key,
    required this.learnedNames,
    required this.onPrimary,
    required this.onGrowth,
    this.principle,
    this.rewardLine,
    this.primaryLabel = '再来一组',
  });

  final List<String> learnedNames;
  final String? principle;
  final String? rewardLine;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback onGrowth;

  static const int maxShown = 3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = learnedNames.length;
    final headline = n > 0 ? '这组你学会了 $n 个' : '你又练了一遍';
    final shown = learnedNames.take(maxShown).toList();
    final rest = n - shown.length;
    return UiContentFrame(
      child: Padding(
        padding: const EdgeInsets.all(UiTokens.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(headline,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in shown)
                  Chip(
                    avatar: const Icon(Icons.star),
                    label: Text(name, style: const TextStyle(fontSize: 16)),
                  ),
                if (rest > 0)
                  Chip(
                    label:
                        Text('还有 $rest 个', style: const TextStyle(fontSize: 16)),
                  ),
              ],
            ),
            if (principle != null && principle!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('你刚才用到的道理：$principle',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: UiTokens.bodyFont)),
            ],
            if (rewardLine != null && rewardLine!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(rewardLine!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: UiTokens.bodyFont)),
            ],
            const SizedBox(height: 24),
            PrimaryActionButton(label: primaryLabel, onPressed: onPrimary),
            const SizedBox(height: 8),
            SecondaryActionButton(label: '看看成长', onPressed: onGrowth),
          ],
        ),
      ),
    );
  }
}

/// 顶栏右侧附加动作（影片、家长、学习……）。
class TopBarAction {
  const TopBarAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// 学科内顶栏（§4）：左上固定「返回」，右上固定「回首页」，五科位置一致。
/// 点击区 ≥ 44×44；图标与返回箭头间距 ≥ 12；退出不弹确认窗，进度由调用方静默保存。
/// [actions] 为额外图标：宽度够（≥520）时依次排在「回首页」前，间距 12；
/// 窄屏收进「更多」菜单，避免一排图标挤在返回箭头旁。
class SubjectTopBar extends StatelessWidget implements PreferredSizeWidget {
  const SubjectTopBar({
    super.key,
    required this.title,
    required this.onBack,
    required this.onHome,
    this.actions = const [],
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onHome;
  final List<TopBarAction> actions;

  /// 图标间最小间距。
  static const double iconGap = 12;

  /// 窄于此宽度，附加动作收进「更多」。
  static const double inlineActionsMinWidth = 520;

  @override
  Size get preferredSize => const Size.fromHeight(UiTokens.minTouch + 8);

  @override
  Widget build(BuildContext context) {
    const touch = BoxConstraints(
        minWidth: UiTokens.minTouch, minHeight: UiTokens.minTouch);
    final inline =
        MediaQuery.sizeOf(context).width >= inlineActionsMinWidth;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            IconButton(
              key: const Key('top-bar-back'),
              tooltip: '返回',
              constraints: touch,
              icon: const Icon(Icons.arrow_back),
              onPressed: onBack,
            ),
            const SizedBox(width: iconGap),
            Expanded(
              child: Text(title,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: iconGap),
            if (actions.isNotEmpty && inline)
              for (final a in actions) ...[
                IconButton(
                  key: Key('top-bar-action-${a.label}'),
                  tooltip: a.label,
                  constraints: touch,
                  icon: Icon(a.icon),
                  onPressed: a.onTap,
                ),
                const SizedBox(width: iconGap),
              ],
            if (actions.isNotEmpty && !inline)
              PopupMenuButton<TopBarAction>(
                key: const Key('top-bar-more'),
                tooltip: '更多',
                constraints: const BoxConstraints(minWidth: 160),
                icon: const Icon(Icons.more_horiz),
                onSelected: (a) => a.onTap(),
                itemBuilder: (_) => [
                  for (final a in actions)
                    PopupMenuItem<TopBarAction>(
                      value: a,
                      height: UiTokens.minTouch,
                      child: Row(children: [
                        Icon(a.icon, size: 20),
                        const SizedBox(width: iconGap),
                        Text(a.label),
                      ]),
                    ),
                ],
              ),
            if (actions.isNotEmpty && !inline) const SizedBox(width: iconGap),
            IconButton(
              key: const Key('top-bar-home'),
              tooltip: '回首页',
              constraints: touch,
              icon: const Icon(Icons.home_outlined),
              onPressed: onHome,
            ),
          ],
        ),
      ),
    );
  }
}

/// 404 与「待接入」页：图标＋一句话＋「回首页」按钮，不显示技术字样（§4）。
class ComingSoonView extends StatelessWidget {
  const ComingSoonView({
    super.key,
    required this.title,
    required this.onHome,
    this.message = '这里还在准备中，先去别处玩玩吧',
  });

  final String title;
  final String message;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: UiContentFrame(
          child: Padding(
            padding: const EdgeInsets.all(UiTokens.pagePadding),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.construction_rounded, size: 72),
                const SizedBox(height: 16),
                Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 24),
                PrimaryActionButton(
                  key: const Key('coming-soon-home'),
                  label: '回首页',
                  onPressed: onHome,
                ),
              ],
            ),
          ),
        ),
      );
}
