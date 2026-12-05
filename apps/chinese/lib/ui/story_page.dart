import 'package:material_ui/material_ui.dart';

import '../data/story_loader.dart';

/// 剧情界面：逐句推进，{玩家} 占位符替换为 [playerName]。
class StoryPage extends StatefulWidget {
  const StoryPage({
    super.key,
    required this.chapter,
    this.playerName = '小朋友',
    this.onFinished,
  });

  final StoryChapter chapter;
  final String playerName;
  final VoidCallback? onFinished;

  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage> {
  int _index = 0;

  bool get _last => _index == widget.chapter.lines.length - 1;

  void _next() {
    if (_last) {
      widget.onFinished?.call();
      Navigator.of(context).maybePop();
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.chapter.lines;
    final text = lines[_index].replaceAll('{玩家}', widget.playerName);
    return Scaffold(
      appBar: AppBar(
        title: Text('第 ${widget.chapter.chapter} 章 ${widget.chapter.lesson}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${_index + 1} / ${lines.length}',
              key: const ValueKey('story-progress'),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Text(
                text,
                key: const ValueKey('story-line'),
                style: const TextStyle(fontSize: 24, height: 1.6),
              ),
            ),
            ElevatedButton(
              key: const ValueKey('story-next'),
              onPressed: _next,
              child: Text(_last ? '完成' : '继续'),
            ),
          ],
        ),
      ),
    );
  }
}
