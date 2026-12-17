// §6B「句中运用」第 2 步：句中选词填空界面。
//
// 上方显示带空缺的句子，下方列出候选词，点选能填进空缺的词。
// 选对则进入下一题；选错提示后可立即重选。全部答完后显示完成与重玩。

import 'package:material_ui/material_ui.dart';

import '../domain/streak.dart';
import '../domain/sentence_fill_session.dart';
import 'learn_page.dart';

class SentenceFillPage extends StatefulWidget {
  const SentenceFillPage({
    super.key,
    required this.config,
    this.onExit,
    this.title = '句中运用 · 选词填空',
    this.onComplete,
  });

  final SentenceFillConfig config;

  /// 页面标题，举一反三等复用时可换。
  final String title;

  /// 由入口注入的返回动作；为空时只显示内容，不显示返回按钮。
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<SentenceFillPage> createState() => _SentenceFillPageState();
}

class _SentenceFillPageState extends State<SentenceFillPage> {
  static const _hintIdle = '读一读，选出能填进空缺处的词';

  late SentenceFillSession _session = _newSession();
  final _streak = Streak();
  String _feedback = _hintIdle;
  bool _wrongNow = false;

  SentenceFillSession _newSession() => SentenceFillSession(widget.config);

  void _pick(int index) {
    setState(() {
      switch (_session.pick(index)) {
        case SentenceFillOutcome.correct:
          _streak.hit();
          _wrongNow = false;
          _feedback = _session.isComplete ? '全部答完！' : _streak.decorate('对了！');
          if (_session.isComplete) widget.onComplete?.call();
        case SentenceFillOutcome.wrong:
          _streak.miss();
          _wrongNow = true;
          _feedback = '这个词放进去意思不通，先看讲解，点「继续」稍后再来一次';
      }
    });
  }

  /// 答错讲解点「继续」：该题放到本组队尾再出一次（CH-RV-92 A2）。
  void _continue() {
    setState(() {
      _session.continueAfterWrong();
      _wrongNow = false;
      _feedback = _hintIdle;
    });
  }

  void _restart() {
    setState(() {
      _session = _newSession();
      _streak.reset();
      _feedback = _hintIdle;
      _wrongNow = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _session.current;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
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
                '已完成 ${_session.solvedCount} / ${_session.total}',
                key: const ValueKey('sf-progress'),
              ),
              const SizedBox(height: 4),
              Text(_feedback, key: const ValueKey('sf-feedback')),
              if (_wrongNow) ...[
                const BackToLearnButton(kind: 'skill'),
                FilledButton(
                  key: const ValueKey('sf-continue'),
                  onPressed: _continue,
                  child: const Text('继续'),
                ),
              ],
              const SizedBox(height: 24),
              if (!_wrongNow && q != null && _streak.needsHint)
                const Text('没关系，这一题给你个提示：看带框的词。', key: ValueKey('hint-note')),
              if (q != null) ...[
                Text(
                  q.sentence,
                  key: const ValueKey('sf-sentence'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 0; i < q.options.length; i++)
                      Material(
                        color: scheme.surfaceContainerHighest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side:
                              !_wrongNow &&
                                  _streak.needsHint &&
                                  q.options[i].id == q.answer.id
                              ? BorderSide(color: scheme.primary, width: 3)
                              : BorderSide.none,
                        ),
                        child: InkWell(
                          key: ValueKey('sf-option-${q.options[i].id}'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: _wrongNow ? null : () => _pick(i),
                          child: SizedBox(
                            height: 64,
                            width: 120,
                            child: Center(
                              child: Text(
                                q.options[i].prompt,
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const Spacer(),
              if (_session.isComplete)
                Text(
                  _streak.summary(_session.total),
                  key: const ValueKey('session-summary'),
                ),
              if (_session.isComplete)
                FilledButton(
                  key: const ValueKey('sf-restart'),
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
