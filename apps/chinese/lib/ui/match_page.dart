// §6B「字义与词义」：字与拼音配对界面。
//
// 左列为本单元生字，右列为打乱后的拼音。先点一个字、再点一个拼音（顺序不限），
// 配对正确则两项锁定变绿，错误则提示后清空选择。全部配对后显示完成与重玩。

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

import '../domain/match_session.dart';
import '../domain/streak.dart';
import 'learn_page.dart';

class MatchPage extends StatefulWidget {
  const MatchPage({
    super.key,
    required this.config,
    this.rightOrder,
    this.onExit,
    this.onComplete,
  });

  final MatchConfig config;

  /// 测试时固定右列顺序；为空时随机打乱。
  final List<int>? rightOrder;

  /// 由入口注入的返回动作；为空时只显示内容，不显示返回按钮。
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<MatchPage> {
  late MatchSession _session = _newSession();
  String _feedback = '先点一个字，再点它的拼音';
  bool _wrongNow = false;
  final _streak = Streak();

  /// CH-66-b A2：刚配错的字，翻出讲解卡（字与正确拼音），点「继续」收起。
  (GameItem, GameItem)? _explain;

  MatchSession _newSession() =>
      MatchSession(widget.config, rightOrder: widget.rightOrder);

  void _tap(MatchSide side, int index) {
    final leftIdx = side == MatchSide.left ? index : _session.selectedLeft;
    final leftItem = leftIdx == null ? null : _session.leftItems[leftIdx];
    setState(() {
      switch (_session.tap(side, index)) {
        case MatchOutcome.correct:
          _wrongNow = false;
          _streak.hit();
          _feedback = _session.isComplete ? '全部配对完成！' : _streak.decorate('对了！');
          if (_session.isComplete) widget.onComplete?.call();
        case MatchOutcome.wrong:
          _wrongNow = true;
          _streak.miss();
          _feedback = '再想想，读一读这个字';
          if (leftItem != null) {
            _explain = widget.config.pairs.firstWhere(
              (p) => p.$1.id == leftItem.id,
            );
          }
        case MatchOutcome.selected:
          break;
      }
    });
  }

  void _restart() {
    setState(() {
      _session = _newSession();
      _feedback = '先点一个字，再点它的拼音';
      _wrongNow = false;
      _explain = null;
      _streak.reset();
    });
  }

  Widget _tile(MatchSide side, int index, GameItem item, bool selected) {
    final matched = _session.isMatched(item.id);
    final scheme = Theme.of(context).colorScheme;
    final color = matched
        ? Colors.green.shade100
        : selected
        ? scheme.primaryContainer
        : scheme.surfaceContainerHighest;
    final key = '${side.name}-${item.id}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: ValueKey(key),
          borderRadius: BorderRadius.circular(12),
          onTap: matched ? null : () => _tap(side, index),
          child: SizedBox(
            height: 64,
            child: Center(
              child: Text(
                item.prompt,
                style: TextStyle(
                  fontSize: side == MatchSide.left ? 32 : 24,
                  color: matched ? Colors.green.shade800 : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final left = _session.leftItems;
    final right = _session.rightItems;
    return Scaffold(
      appBar: AppBar(
        title: const Text('字义与词义 · 字音配对'),
        leading: widget.onExit == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: '返回',
                onPressed: widget.onExit,
              ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                '已配对 ${_session.matchedCount} / ${left.length}',
                key: const ValueKey('progress'),
              ),
              const SizedBox(height: 4),
              Text(_feedback, key: const ValueKey('feedback')),
              if (_wrongNow) const BackToLearnButton(kind: 'char'),
              if (_explain != null) ...[
                Card(
                  key: const ValueKey('explain-card'),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '「${_explain!.$1.prompt}」读「${_explain!.$2.prompt}」。'
                      '再试一次，把它配对好。',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('explain-continue'),
                  onPressed: () => setState(() {
                    _explain = null;
                    _wrongNow = false;
                    _feedback = '先点一个字，再点它的拼音';
                  }),
                  child: const Text('继续'),
                ),
              ],
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            for (var i = 0; i < left.length; i++)
                              _tile(
                                MatchSide.left,
                                i,
                                left[i],
                                _session.selectedLeft == i,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          children: [
                            for (var i = 0; i < right.length; i++)
                              _tile(
                                MatchSide.right,
                                i,
                                right[i],
                                _session.selectedRight == i,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_session.isComplete)
                Text(
                  _streak.summary(left.length),
                  key: const ValueKey('session-summary'),
                ),
              if (_session.isComplete)
                FilledButton(
                  key: const ValueKey('restart'),
                  onPressed: _restart,
                  child: const Text('再玩一次'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
