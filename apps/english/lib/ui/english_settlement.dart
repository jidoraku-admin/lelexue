import '../domain/item_result.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';
import 'package:shared/widgets/unit_templates.dart'
    show kTemplateWideBreakpoint;
import 'package:shared/widgets/settlement_templates.dart';

import '../data/mastery_publisher.dart';
import '../data/progress_store.dart';
import '../data/progress_sync_scope.dart';
import '../data/unit_index.dart';
import 'english_session.dart';

/// 英语玩法统一结算页（EN-T-400）：套共通的 [SettlementPanel]。
/// 乐乐按成绩给表情，星级随首次正确率，按钮为「下一步 / 回到课 / 再来一组」，
/// 「这一局学到了什么」点开看课本里已有的释义，不另写内容。
/// 一局玩法的成绩：首次答对数、总数、这一局学到的条目。
class GameOutcome {
  const GameOutcome({
    required this.firstTryCorrect,
    required this.total,
    required this.learned,
    this.items = const [],
  });
  final int firstTryCorrect;
  final int total;
  final List<SettlementLearnedItem> learned;

  /// 每个词/句的首答结果（EN-T-802）；旧调用方不给就是空。
  final List<ItemResult> items;
}

class EnglishSettlement extends StatelessWidget {
  const EnglishSettlement({
    super.key,
    required this.firstTryCorrect,
    required this.total,
    required this.learned,
    this.items = const [],
    required this.onReplay,
    required this.onBack,
    this.replayLabel = '再来一组',
    this.completed = true,
    this.onResult,
    this.onEmbeddedFinish,
    this.onNext,
    this.title = '练习结算',
    this.hasDare = false,
  });

  /// 顶栏标题。
  final String title;

  /// 这一课有没有「闯」（LessonLampFacts.hasDare）；没有就隐藏环节条里的「闯」。
  final bool hasDare;

  /// 「下一步」（EN-T-682）：默认回到课，由课页的「下一步」接着走。
  final VoidCallback? onNext;

  /// 练一练（EN-T-494）里嵌套玩时给出：不显示本局结算页，改把成绩交给外层，由外层统一结算。
  final void Function(GameOutcome outcome)? onEmbeddedFinish;

  /// 结算页出现时只调用一次（课内练把玩法当「练」步骤时，用来回写步骤星级）。
  final void Function(int firstTryCorrect, int total)? onResult;

  final int firstTryCorrect;
  final int total;
  final List<SettlementLearnedItem> learned;

  /// 每个词/句的首答结果，嵌入玩法交结果时一并交给外层。
  final List<ItemResult> items;
  final VoidCallback onReplay;
  final VoidCallback onBack;
  final String replayLabel;

  /// 做完一组才会进入本结算页，默认 true（EN-T-530）：0 星也写「调整之后做成了」。
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final embedded = onEmbeddedFinish;
    if (embedded != null) {
      return _ResultOnce(
        onResult: () => embedded(
          GameOutcome(
            firstTryCorrect: firstTryCorrect,
            total: total,
            learned: learned,
            items: items,
          ),
        ),
        child: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return _build();
  }

  /// 版面走共通模板（settlement_templates）：主区 [SettlementLayout]（宽屏左乐乐星级、右错题卡），
  /// 底栏 [LessonBottomBar]：没到 1★ 主按钮是「再练一组」，到了 1★ 主按钮是「下一步」。
  Widget _build() => _ResultOnce(
    onResult: () => onResult?.call(firstTryCorrect, total),
    // 与各科结算一致：顶部返回箭头 + 标题 + 「学 / 练 / 闯」环节条（结算属于「练」）。
    child: LessonScaffold(
      subject: 'english',
      title: title,
      phase: 1,
      // 英语目前没有「闯」：与学习页一致，不显示（有闯的课传 hasDare: true）。
      hiddenPhases: hasDare ? const {} : const {2},
      onClose: onBack,
      body: Builder(
        builder: (context) {
          final reached = settlementStars(firstTryCorrect, total) >= 1;
          // 调用方没改过按钮名（默认「再来一组」）时，按模板规则：没到 1★ 再练、到了 1★ 再玩。
          final replayText = replayLabel != '再来一组'
              ? replayLabel
              : (reached ? '再玩一组' : '再练一组');
          const learnedTitle = '这一局学到了什么';
          final wide =
              MediaQuery.sizeOf(context).width >= kTemplateWideBreakpoint;
          Widget main;
          if (wide && learned.isNotEmpty) {
            // 电脑：左右两块垂直居中，错题卡高度随内容（共用 SettlementLayout 会把卡拉满整屏）。
            main = Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 5,
                        child: SizedBox(
                          height: 400,
                          child: SettlementPanel(
                            firstTryCorrect: firstTryCorrect,
                            total: total,
                            completed: completed,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 6,
                        child: LxCard(
                          key: const Key('english-settlement-learned-card'),
                          padding: const EdgeInsets.all(20),
                          child: SettlementLearnedList(
                            items: learned,
                            title: learnedTitle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          } else {
            main = SettlementLayout(
              firstTryCorrect: firstTryCorrect,
              total: total,
              learned: learned,
              learnedTitle: learnedTitle,
              completed: completed,
              learnedCardKey: const Key('english-settlement-learned-card'),
            );
          }
          return Column(
            children: [
              Expanded(child: main),
              LessonBottomBar(
                reached: reached,
                replay: (
                  label: replayText,
                  key: const ValueKey('english-settlement-replay'),
                  onTap: onReplay,
                ),
                forward: (
                  label: '下一步',
                  key: const ValueKey('english-settlement-next'),
                  onTap: onNext ?? onBack,
                ),
                backToLesson: (
                  label: '回到课',
                  key: const ValueKey('english-settlement-back'),
                  onTap: onBack,
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _ResultOnce extends StatefulWidget {
  const _ResultOnce({required this.child, this.onResult});
  final Widget child;
  final VoidCallback? onResult;

  @override
  State<_ResultOnce> createState() => _ResultOnceState();
}

class _ResultOnceState extends State<_ResultOnce> {
  @override
  void initState() {
    super.initState();
    final cb = widget.onResult;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      cb?.call();
      // 结算出现即补传待同步进度（EN-T-682），不再只等启动与回到前台。
      if (mounted) {
        ProgressSyncScope.flushNow(context);
        final sender = EnglishSession.masterySenderOf(context);
        final identity = EnglishSession.identityOf(context);
        if (sender != null) {
          unawaited(
            flushPendingMastery(
              publisher: MasteryPublisher(identity: identity, sender: sender),
            ),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 结算出现即补发各单元排队中的掌握事件（EN-T-682）；失败保留队列，不抛错。
Future<int> flushPendingMastery({
  required MasteryPublisher publisher,
  Future<List<UnitIndexEntry>> Function()? loadUnits,
}) async {
  var sent = 0;
  try {
    final units = await (loadUnits ?? () => const UnitIndex().load())();
    for (final u in units) {
      final store = ProgressStore(unitCode: u.code);
      final progress = await store.load();
      if (progress.pendingAchievements.isEmpty) continue;
      final n = await publisher.flush(progress);
      if (n > 0) {
        await store.save(progress);
        sent += n;
      }
    }
  } catch (_) {}
  return sent;
}
