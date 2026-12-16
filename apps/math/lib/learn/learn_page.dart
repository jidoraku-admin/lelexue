// 学习关播放器（MA-46-b）：一屏一件事，可重看；check 答错只重放对应屏，不出失败画面。
// 无倒计时、无闪烁（0043）。demo 屏首期为文字说明，可操作演示由 demoKind 后续接入。
import 'package:material_ui/material_ui.dart';

import '../layout/math_layout.dart';
import 'learn_data.dart';

class LearnPage extends StatefulWidget {
  const LearnPage({
    super.key,
    required this.lesson,
    required this.title,
    required this.onFinished,
    this.initialScreen = 0,
  });

  final LearnLesson lesson;
  final String title;

  /// 学完最后一屏后调用一次。
  final VoidCallback onFinished;
  final int initialScreen;

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  late int _i = widget.initialScreen.clamp(0, widget.lesson.screens.length - 1);
  int? _picked;
  bool _wrong = false;

  LearnScreen get _s => widget.lesson.screens[_i];
  bool get _last => _i == widget.lesson.screens.length - 1;

  void _go(int i) => setState(() {
    _i = i.clamp(0, widget.lesson.screens.length - 1);
    _picked = null;
    _wrong = false;
  });

  void _next() {
    if (_last) {
      widget.onFinished();
      Navigator.of(context).maybePop();
      return;
    }
    _go(_i + 1);
  }

  void _pick(int idx) => setState(() {
    _picked = idx;
    _wrong = idx != _s.check!.answer;
  });

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final total = widget.lesson.screens.length;
    return Scaffold(
      appBar: AppBar(title: Text('学 · ${widget.title}')),
      body: MathContentWidth(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${_i + 1} / $total',
                key: const Key('learn-progress'),
                textAlign: TextAlign.end,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  key: Key('learn-screen-${s.type.name}'),
                  child: _body(s),
                ),
              ),
              _footer(s),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(LearnScreen s) {
    final style = Theme.of(context).textTheme.titleMedium;
    switch (s.type) {
      case LearnScreenType.check:
        final c = s.check;
        if (c == null) return Text(s.text, style: style);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(c.stem, style: style),
            const SizedBox(height: 12),
            for (final (i, o) in c.options.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  key: Key('learn-option-$i'),
                  onPressed: _picked == null || _wrong ? () => _pick(i) : null,
                  child: Text(o),
                ),
              ),
            if (_wrong)
              Text(
                '再看一遍这一屏，就找到办法啦。',
                key: const Key('learn-check-hint'),
                style: style,
              ),
            if (_picked != null && !_wrong)
              Text('答对了！', key: const Key('learn-check-ok'), style: style),
          ],
        );
      case LearnScreenType.keypoints:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('本课要点', style: style),
            const SizedBox(height: 8),
            for (final k in s.keyPoints)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• $k'),
              ),
          ],
        );
      case LearnScreenType.scene:
      case LearnScreenType.demo:
      case LearnScreenType.method:
        return Text(s.text, style: style);
    }
  }

  Widget _footer(LearnScreen s) {
    final isCheck = s.type == LearnScreenType.check && s.check != null;
    return Row(
      children: [
        if (_i > 0)
          TextButton(
            key: const Key('learn-prev'),
            onPressed: () => _go(_i - 1),
            child: const Text('上一屏'),
          ),
        const Spacer(),
        if (isCheck && _wrong)
          FilledButton(
            key: const Key('learn-replay'),
            onPressed: () => _go(s.check!.replayScreen),
            child: const Text('回去看看'),
          )
        else
          FilledButton(
            key: const Key('learn-next'),
            onPressed: isCheck && _picked == null ? null : _next,
            child: Text(_last ? '学完啦' : '下一屏'),
          ),
      ],
    );
  }
}
