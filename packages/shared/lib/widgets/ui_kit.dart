import 'package:material_ui/material_ui.dart';

/// 整体 UI 视觉令牌与通用组件（S-52-b，依据 docs/architecture/shared/ui-layout-visual.md）。
/// 只负责外观；不计算经验、星级、解锁，不调用接口。
class UiTokens {
  const UiTokens._();

  /// 背景：浅暖白，非纯白（§2）。
  static const Color background = Color(0xFFFFFBF5);
  static const double cardRadius = 16;
  static const double buttonRadius = 28;
  static const double pagePadding = 16;
  static const double wideBreakpoint = 720;
  static const double maxContentWidth = 960;
  static const double minTouch = 48;
  static const double primaryButtonHeight = 56;
  static const double bodyFont = 16;
  static const double buttonFont = 18;
  static const double progressHeight = 8;

  /// 学科色（§2）：只用于图标底、卡片边条、进度条。
  static const Map<String, Color> subjectColors = {
    'english': Colors.indigo,
    'math': Colors.teal,
    'chinese': Colors.deepOrange,
    'physics': Colors.blue,
    'chemistry': Color(0xFF2E7D32),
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

  static ThemeData theme() => ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        scaffoldBackgroundColor: background,
        // 正文 ≥16、题干与按钮 ≥18、标题 ≥22（§2）。
        textTheme: const TextTheme(
          bodyLarge: TextStyle(fontSize: 18),
          bodyMedium: TextStyle(fontSize: bodyFont),
          bodySmall: TextStyle(fontSize: 14),
          labelLarge: TextStyle(fontSize: buttonFont),
          titleLarge: TextStyle(fontSize: titleFont),
        ),
        // 可点区域 ≥48×48（§2）。
        materialTapTargetSize: MaterialTapTargetSize.padded,
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
              minimumSize: const Size(minTouch, minTouch)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(minTouch, primaryButtonHeight),
            textStyle: const TextStyle(fontSize: buttonFont),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(minTouch, minTouch),
            textStyle: const TextStyle(fontSize: buttonFont),
          ),
        ),
      );
}

/// 页面内容居中限宽 960（§2）。
class UiContentFrame extends StatelessWidget {
  const UiContentFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: UiTokens.maxContentWidth),
          child: child,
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
  Widget build(BuildContext context) => SizedBox(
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

/// 学科内顶栏（§4）：左上固定「返回」，右上固定「回首页」，五科位置一致。
/// 点击区 ≥ 48×48；退出不弹确认窗，进度由调用方静默保存。
class SubjectTopBar extends StatelessWidget implements PreferredSizeWidget {
  const SubjectTopBar({
    super.key,
    required this.title,
    required this.onBack,
    required this.onHome,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onHome;

  @override
  Size get preferredSize => const Size.fromHeight(UiTokens.minTouch + 8);

  @override
  Widget build(BuildContext context) {
    const touch = BoxConstraints(
        minWidth: UiTokens.minTouch, minHeight: UiTokens.minTouch);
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
            Expanded(
              child: Text(title,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w600)),
            ),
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
