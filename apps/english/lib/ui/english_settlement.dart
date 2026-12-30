import '../domain/item_result.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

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
    this.summary,
  });

  /// 按知识点的小结（EN-T-802），放在按钮上方。
  final Widget? summary;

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

  /// 矮屏（高度不足 700，如 360×640）：面板自带的按钮在内容末尾，
  /// 和下面固定的「再练一次」挤在一起，「下一步」只露半截；
  /// 改为三个按钮都固定在底部、内容区单独滚动，永远够得着（重玩复验，v17 走查）。
  static const double _shortScreen = 700;

  Widget _build() => _ResultOnce(
    onResult: () => onResult?.call(firstTryCorrect, total),
    child: Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final short = box.maxHeight.isFinite && box.maxHeight < _shortScreen;
          return Column(
            children: [
              Expanded(
                child: SettlementPanel(
                  firstTryCorrect: firstTryCorrect,
                  total: total,
                  completed: completed,
                  learned: learned,
                  nextLabel: '下一步',
                  onNext: short ? null : (onNext ?? onBack),
                  onBackToLesson: short ? null : onBack,
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (summary != null) ...[
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 96),
                            child: SingleChildScrollView(child: summary),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (short) ...[
                          LxButton.primary(
                            key: const ValueKey('english-settlement-next'),
                            label: '下一步',
                            onPressed: onNext ?? onBack,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: LxButton.secondary(
                                  key: const ValueKey(
                                    'english-settlement-replay',
                                  ),
                                  label: replayLabel,
                                  onPressed: onReplay,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: LxButton.secondary(
                                  key: const ValueKey(
                                    'english-settlement-back',
                                  ),
                                  label: '回到课',
                                  onPressed: onBack,
                                ),
                              ),
                            ],
                          ),
                        ] else
                          LxButton.secondary(
                            key: const ValueKey('english-settlement-replay'),
                            label: replayLabel,
                            onPressed: onReplay,
                          ),
                      ],
                    ),
                  ),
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
