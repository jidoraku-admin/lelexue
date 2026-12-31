/// 统一结算页组件（S-73-a）。只接收数据，不调用接口，不计算经验或积分。
/// 星级随首次正确率变化；乐乐按成绩换表情；提供「下一步 / 再玩一组 / 回到课」按钮；
/// 可选显示新得古籍或经验提示。不显示任何内部编号或字样。
library settlement_panel;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show MaterialTapTargetSize, TextButton;

import 'lx_ui.dart';
import 'mascot.dart';
import 'star_rating.dart';

/// 星级：按首次正确率给 0～3 星，口径见 [starsForAccuracy]（全站唯一一套）。
/// 答对 3/6（50%）只得一星，不再白送三星。
int settlementStars(int firstTryCorrect, int total) =>
    starsForAccuracy(firstTryCorrect, total);

/// 乐乐表情：三星开心，两星加油，其余想一想（鼓励而不责备）。
MascotPose settlementPose(int stars) => switch (stars) {
      3 => MascotPose.happy,
      2 => MascotPose.cheer,
      _ => MascotPose.think,
    };

/// 标题按「是否做成」取（S-76-g、S-76-o）：做成了（学科传 completed: true）1 星以上用肯定语；
/// 0 星＝没有一次通过，如实说「这一关还没过」并鼓励再试，不写「做成了」；
/// 真的没做成（中途退出）用「别灰心，再来一次」。
String settlementHeadline(int stars, {bool completed = false}) {
  if (!completed) {
    return switch (stars) {
      3 => '太棒了！',
      2 => '做得不错！',
      1 => '再练一练就更好了',
      _ => '别灰心，再来一次',
    };
  }
  return switch (stars) {
    3 => '太棒了！',
    2 => '做得不错！',
    1 => '做成了，再练一练更好',
    _ => '这一关还没过，再试一次',
  };
}

/// 完成但 0 星时的副文案（S-76-o）：说明可以再试、再试就能拿星；其余情况不显示。
String? settlementSubline(int stars, {bool completed = false}) =>
    completed && stars == 0 ? '再试一次，就能拿到星星' : null;

/// 本局学到的一个知识点：标题 + 各科已有的讲解文字（不另写）。
class SettlementLearnedItem {
  const SettlementLearnedItem({required this.title, required this.explanation});
  final String title;
  final String explanation;
}

/// 固定按钮时内容区至少要有的高度（够放乐乐、标题、星级与一行成绩），不够就整页滚动。
const double _kMinPinnedContentHeight = 300;

class SettlementPanel extends StatelessWidget {
  const SettlementPanel({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    this.rewardText,
    this.learned = const [],
    this.learnedTitle = '这一局学到了什么',
    this.onNext,
    this.onReplay,
    this.onBackToLesson,
    this.nextLabel = '下一步',
    this.completed = false,
    this.pinActions = false,
    this.backAsLink = false,
    this.replayLabel = '再玩一组',
    this.backLabel = '回到课',
    this.bottomBarHeight = 0,
    this.starsOverride,
    this.showStars = true,
    this.headlineOverride,
  });

  /// 非 null 时用它代替按正确率算出的星数（0～3）；默认 null，各科行为不变。
  final int? starsOverride;

  /// false 时不显示星级（小关、补一补等不计星的场景）。默认 true。
  final bool showStars;

  /// 非 null 时用它代替默认标题与副文案。默认 null。
  final String? headlineOverride;

  /// 外层固定底栏高度（手机上压在结算页下方的底栏）。整页可滚动，内容底部留白 = 底栏高 + 16，
  /// 列表最后一行与按钮不被底栏遮住。默认 0，布局与现有 golden 不变。
  final double bottomBarHeight;

  /// 首次作答就答对的题数。
  final int firstTryCorrect;
  final int total;

  /// 可选：新得古籍或经验提示，例如「获得古籍《论语》」「经验 +20」。
  final String? rewardText;

  /// 可选：「这一局学到了什么」，列出本局涉及的知识点，点开看讲解（S-73-d）。
  final List<SettlementLearnedItem> learned;

  /// 「学到了什么」一栏的标题；数学列错题时改写成「这一局的错题」。
  final String learnedTitle;
  final VoidCallback? onNext;
  final VoidCallback? onReplay;
  final VoidCallback? onBackToLesson;
  final String nextLabel;

  /// 本局是否做成。默认 false（保持各科现有标题与 golden 不变）；学科确认本局做成时传 true。
  final bool completed;

  /// 按钮固定在底部、内容区单独滚动（S-76-g）。默认 false 保持各科现有布局与 golden；各科接入时传 true。
  final bool pinActions;

  /// 统一操作体验：true 时主按钮=[onNext]、次按钮=[onReplay]，[onBackToLesson] 变成小字链接
  /// （点击区≥44px）。默认 false，布局与现有 golden 完全不变。
  final bool backAsLink;

  /// 「再来一次」按钮文案，默认保持「再玩一组」。
  final String replayLabel;

  /// 「回到课」按钮/链接文案。
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    final stars =
        (starsOverride ?? settlementStars(firstTryCorrect, total)).clamp(0, 3);
    final shown = total <= 0 ? 0 : firstTryCorrect.clamp(0, total);
    return LayoutBuilder(
      builder: (context, box) {
        // 小屏（高度不足 600，或字体放大后）：缩小乐乐、按钮随内容一起滚动，
        // 星级与列表不被压缩（S-78-a）。
        final scale = MediaQuery.maybeOf(context)?.textScaler.scale(1) ?? 1;
        final compact = box.maxHeight.isFinite &&
            box.maxWidth < 600 &&
            (box.maxHeight < 600 || box.maxHeight < 600 * scale);
        // 固定按钮只在剩余高度够放下内容区时才用（S-81-a）：嵌进课页壳后可用高度常被
        // 外层固定底栏吃掉，若仍固定按钮，内容区视口会被挤成 0 高，星与列表不可见也滚不动。
        final buttons = (onNext != null ? 1 : 0) +
            (onReplay != null ? 1 : 0) +
            (onBackToLesson != null ? 1 : 0);
        final actionsH = buttons * 60.0 + 16;
        final canPin = !box.maxHeight.isFinite ||
            box.maxHeight - actionsH >= _kMinPinnedContentHeight;
        if (pinActions && canPin) return _buildPinned(stars, shown, compact);
        return _buildScrolling(stars, shown, compact);
      },
    );
  }

  Widget _buildScrolling(int stars, int shown, bool compact) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, bottomBarHeight > 0 ? bottomBarHeight + 16 : 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ..._content(stars, shown, compact: compact),
              SizedBox(height: compact ? 16 : 24),
              ..._actions(compact: compact),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(int stars, int shown, {bool compact = false}) => [
        Mascot(settlementPose(stars), size: compact ? 56 : 140),
        SizedBox(height: compact ? 6 : 12),
        Text(
          headlineOverride ?? settlementHeadline(stars, completed: completed),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: compact ? 20 : 24,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
        SizedBox(height: compact ? 6 : 12),
        if ((headlineOverride == null && showStars
                ? settlementSubline(stars, completed: completed)
                : null)
            case final sub?) ...[
          Text(
            sub,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: LxColors.textSecondary),
          ),
          SizedBox(height: compact ? 4 : 8),
        ],
        if (showStars) ...[
          LxStars(count: stars, size: 44),
          SizedBox(height: compact ? 4 : 8),
        ],
        Text(
          '一次答对 $shown / $total 题',
          style: const TextStyle(fontSize: 16, color: LxColors.textSecondary),
        ),
        if (rewardText != null && rewardText!.isNotEmpty) ...[
          SizedBox(height: compact ? 8 : 16),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 6 : 10),
            decoration: BoxDecoration(
              color: LxColors.explainBg,
              borderRadius: BorderRadius.circular(LxTheme.cardRadius),
            ),
            child: Text(
              rewardText!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: LxColors.text,
              ),
            ),
          ),
        ],
        if (learned.isNotEmpty) ...[
          const SizedBox(height: 16),
          SettlementLearnedList(items: learned, title: learnedTitle),
        ],
      ];

  List<Widget> _linkActions() => [
        if (onNext != null) LxButton.primary(label: nextLabel, onPressed: onNext),
        if (onReplay != null) ...[
          if (onNext != null) const SizedBox(height: 12),
          LxButton.secondary(label: replayLabel, onPressed: onReplay),
        ],
        if (onBackToLesson != null) ...[
          const SizedBox(height: 4),
          TextButton(
            onPressed: onBackToLesson,
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              tapTargetSize: MaterialTapTargetSize.padded,
              foregroundColor: LxColors.textSecondary,
            ),
            child: Text(backLabel, style: const TextStyle(fontSize: 14)),
          ),
        ],
      ];

  List<Widget> _actions({bool compact = false}) => [
        if (backAsLink) ..._linkActions() else if (compact && onReplay != null && onBackToLesson != null) ...[
          if (onNext != null)
            LxButton.primary(label: nextLabel, onPressed: onNext),
          if (onNext != null) const SizedBox(height: 8),
          // 小屏：两个次要按钮并排，给内容区多留高度（S-78-a）。
          Row(
            children: [
              Expanded(
                  child:
                      LxButton.secondary(label: replayLabel, onPressed: onReplay)),
              const SizedBox(width: 8),
              Expanded(
                child:
                    LxButton.secondary(label: backLabel, onPressed: onBackToLesson),
              ),
            ],
          ),
        ] else ...[
          if (onNext != null)
            LxButton.primary(label: nextLabel, onPressed: onNext),
          if (onReplay != null) ...[
            const SizedBox(height: 12),
            LxButton.secondary(label: replayLabel, onPressed: onReplay),
          ],
          if (onBackToLesson != null) ...[
            const SizedBox(height: 12),
            LxButton.secondary(label: backLabel, onPressed: onBackToLesson),
          ],
        ],
      ];

  Widget _buildPinned(int stars, int shown, bool compact) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, compact ? 8 : 24, 24, 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _content(stars, shown, compact: compact),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 16 + bottomBarHeight),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _actions(compact: compact)),
          ),
        ),
      ],
    );
  }
}

/// 「这一局学到了什么」：每个知识点一行，点开显示讲解，再点收起。
class SettlementLearnedList extends StatefulWidget {
  const SettlementLearnedList({
    super.key,
    required this.items,
    this.title = '这一局学到了什么',
  });
  final List<SettlementLearnedItem> items;
  final String title;

  @override
  State<SettlementLearnedList> createState() => _SettlementLearnedListState();
}

class _SettlementLearnedListState extends State<SettlementLearnedList> {
  final Set<int> _open = {};

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: LxColors.text,
          ),
        ),
        for (var i = 0; i < widget.items.length; i++) ...[
          const SizedBox(height: 8),
          Semantics(
            button: true,
            expanded: _open.contains(i),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(
                () => _open.contains(i) ? _open.remove(i) : _open.add(i),
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: LxColors.explainBg,
                  borderRadius: BorderRadius.circular(LxTheme.cardRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.items[i].title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: LxColors.text,
                            ),
                          ),
                        ),
                        Text(
                          _open.contains(i) ? '收起' : '点开看',
                          style: const TextStyle(
                            fontSize: 14,
                            color: LxColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    if (_open.contains(i)) ...[
                      const SizedBox(height: 6),
                      Text(
                        widget.items[i].explanation,
                        style: const TextStyle(
                          fontSize: 15,
                          color: LxColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
