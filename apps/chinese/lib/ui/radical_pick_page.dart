// §6B「字义与词义」第 1 步：偏旁选字界面。
//
// 上方显示偏旁，下方列出候选字，点选带该偏旁的字。
// 选对则进入下一题；选错提示后可立即重选。全部答完后显示完成与重玩。

import 'package:material_ui/material_ui.dart';

import '../domain/streak.dart';
import '../domain/radical_pick_session.dart';
import 'learn_page.dart';

class RadicalPickPage extends StatefulWidget {
  const RadicalPickPage({
    super.key,
    required this.config,
    this.onExit,
    this.onComplete,
  });

  final RadicalPickConfig config;

  /// 由入口注入的返回动作；为空时只显示内容，不显示返回按钮。
  final VoidCallback? onExit;

  /// 本步全部完成（通关）时回调一次，供入口记录单元进度。
  final VoidCallback? onComplete;

  @override
  State<RadicalPickPage> createState() => _RadicalPickPageState();
}

class _RadicalPickPageState extends State<RadicalPickPage> {
  static const _hintIdle = '看偏旁，点选带这个偏旁的字';

  late RadicalPickSession _session = _newSession();
  final _streak = Streak();
  String _feedback = _hintIdle;
  bool _wrongNow = false;

  /// CH-66-b A2：刚答错的题，翻出讲解卡；点「继续」后本组队尾再出一次。
  RadicalQuestion? _explain;

  RadicalPickSession _newSession() =>
      RadicalPickSession(widget.config, requeueOnWrong: true);

  void _pick(int index) {
    final asked = _session.current;
    setState(() {
      switch (_session.pick(index)) {
        case RadicalOutcome.correct:
          _streak.hit();
          _wrongNow = false;
          _feedback = _session.isComplete ? '全部答完！' : _streak.decorate('对了！');
          if (_session.isComplete) widget.onComplete?.call();
        case RadicalOutcome.wrong:
          _streak.miss();
          _wrongNow = true;
          _explain = asked;
          _feedback = '再看看，这个字的偏旁不一样';
      }
    });
  }

  void _restart() {
    setState(() {
      _session = _newSession();
      _streak.reset();
      _feedback = _hintIdle;
      _wrongNow = false;
      _explain = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _session.current;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('字义与词义 · 偏旁选字'),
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
                key: const ValueKey('progress'),
              ),
              const SizedBox(height: 4),
              Text(_feedback, key: const ValueKey('feedback')),
              if (_wrongNow) const BackToLearnButton(kind: 'char'),
              const SizedBox(height: 24),
              if (_explain == null && q != null && _streak.needsHint)
                const Text('没关系，这一题给你个提示：看带框的字。', key: ValueKey('hint-note')),
              if (_explain != null) ...[
                Card(
                  key: const ValueKey('explain-card'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      '偏旁「${_explain!.radical}」的字是「${_explain!.answer.prompt}」。'
                      '这一题本组末尾再来一次。',
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const ValueKey('explain-continue'),
                  onPressed: () => setState(() {
                    _explain = null;
                    _wrongNow = false;
                    _feedback = _hintIdle;
                  }),
                  child: const Text('继续'),
                ),
              ] else if (q != null) ...[
                Text(
                  q.radical,
                  key: const ValueKey('radical'),
                  style: const TextStyle(fontSize: 48),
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
                              _streak.needsHint &&
                                  q.options[i].id == q.answer.id
                              ? BorderSide(color: scheme.primary, width: 3)
                              : BorderSide.none,
                        ),
                        child: InkWell(
                          key: ValueKey('option-${q.options[i].id}'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _pick(i),
                          child: SizedBox(
                            width: 88,
                            height: 88,
                            child: Center(
                              child: Text(
                                q.options[i].prompt,
                                style: const TextStyle(fontSize: 36),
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
