import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'chapter_progress.dart';
import 'main.dart' show FirstSlicePage;
import 'p2_speed_page.dart';
import 'p3_uniform_page.dart';
import 'p4_frame_page.dart';

/// hub 调用的学科入口（hub 契约第 2 节）。
///
/// 只接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// 独立运行的 main.dart 保留，不受影响。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
}) {
  return _PhysicsEntry(userId: userId, onExit: onExit);
}

/// 测试用入口：可以预先设定已通关的关卡，不必逐关作答。
@visibleForTesting
Widget buildSubjectEntryForTest({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Set<String> initialPassed = const <String>{},
}) {
  return _PhysicsEntry(
    userId: userId,
    onExit: onExit,
    initialProgress: ChapterOneProgress(initialPassed),
  );
}

class _PhysicsEntry extends StatefulWidget {
  const _PhysicsEntry({
    required this.userId,
    required this.onExit,
    this.initialProgress = const ChapterOneProgress(),
  });

  // 掌握度事件接入前暂不使用；保留以符合契约。
  final UserId userId;
  final VoidCallback onExit;
  final ChapterOneProgress initialProgress;

  @override
  State<_PhysicsEntry> createState() => _PhysicsEntryState();
}

class _LevelSpec {
  const _LevelSpec(this.id, this.label, this.page);
  final String id;
  final String label;
  final Widget Function() page;
}

final List<_LevelSpec> _levels = [
  _LevelSpec('p1', 'P1 赛道测速：刻度尺读数', () => const FirstSlicePage()),
  _LevelSpec('p2', 'P2 测量小车的平均速度', () => const P2SpeedPage()),
  _LevelSpec('p3', 'P3 判断匀速与变速', () => const P3UniformPage()),
  _LevelSpec('p4', 'P4 选择参照物', () => const P4FramePage()),
];

class _PhysicsEntryState extends State<_PhysicsEntry> {
  late ChapterOneProgress _progress = widget.initialProgress;

  Future<void> _open(_LevelSpec level) async {
    final passed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => level.page()));
    if (!mounted || passed != true) return;
    setState(() => _progress = _progress.withPassed(level.id));
  }

  String _statusOf(String id) {
    if (_progress.isPassed(id)) return '已通关';
    if (_progress.isUnlocked(id)) return '可挑战';
    final i = chapterOneLevelOrder.indexOf(id);
    return '请先通关 ${_levels[i - 1].id.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('乐乐学·物理'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onExit,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final level in _levels) ...[
            ElevatedButton(
              onPressed: _progress.isUnlocked(level.id)
                  ? () => _open(level)
                  : null,
              child: Text(level.label),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 12),
              child: Text(
                _statusOf(level.id),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          if (_progress.allPassed)
            Card(
              child: ListTile(
                leading: const Icon(Icons.emoji_events),
                title: Text('获得徽章：$chapterOneBadgeName'),
                subtitle: const Text('第一章四关全部通关。'),
              ),
            ),
        ],
      ),
    );
  }
}
