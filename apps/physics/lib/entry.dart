import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'main.dart' show FirstSlicePage;
import 'p2_speed_page.dart';
import 'p3_uniform_page.dart';
import 'p4_frame_page.dart';
import 'progress/chapter_one_progress.dart';

/// hub 调用的学科入口（hub 契约第 2 节）。
///
/// 只接收 [userId] 与 [subject]，返回时调用 [onExit]，由 hub 回到入口页。
/// 独立运行的 main.dart 保留，不受影响。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
}) {
  return PhysicsEntry(userId: userId, onExit: onExit);
}

/// 物理入口页。闯关进度只保存在本页状态中，持久化待 #23。
class PhysicsEntry extends StatefulWidget {
  const PhysicsEntry({
    super.key,
    required this.userId,
    required this.onExit,
    this.initialProgress = const ChapterOneProgress(),
  });

  // 掌握度事件接入前暂不使用；保留以符合契约。
  final UserId userId;
  final VoidCallback onExit;
  final ChapterOneProgress initialProgress;

  @override
  State<PhysicsEntry> createState() => _PhysicsEntryState();
}

class _PhysicsEntryState extends State<PhysicsEntry> {
  late ChapterOneProgress _progress = widget.initialProgress;

  /// 关卡页完成时以 true 返回；返回 true 才记为通关。
  Future<void> _open(String slice, Widget page) async {
    final passed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => page));
    if (passed == true && mounted) {
      setState(() => _progress = _progress.markPassed(slice));
    }
  }

  Widget _sliceButton({
    required String slice,
    required String label,
    required Widget page,
  }) {
    final unlocked = _progress.isUnlocked(slice);
    final passed = _progress.isPassed(slice);
    return ElevatedButton(
      onPressed: unlocked ? () => _open(slice, page) : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!unlocked) ...[
            const Icon(Icons.lock, size: 18),
            const SizedBox(width: 6),
          ],
          Text(label),
          if (passed) ...[
            const SizedBox(width: 6),
            const Icon(Icons.check_circle, size: 18),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badge = _progress.badgeEarned;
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
          _sliceButton(
            slice: 'P1',
            label: 'P1 赛道测速：刻度尺读数',
            page: const FirstSlicePage(),
          ),
          const SizedBox(height: 12),
          _sliceButton(
            slice: 'P2',
            label: 'P2 测量小车的平均速度',
            page: const P2SpeedPage(),
          ),
          const SizedBox(height: 12),
          _sliceButton(
            slice: 'P3',
            label: 'P3 判断匀速与变速',
            page: const P3UniformPage(),
          ),
          const SizedBox(height: 12),
          _sliceButton(
            slice: 'P4',
            label: 'P4 选择参照物',
            page: const P4FramePage(),
          ),
          const SizedBox(height: 24),
          Card(
            key: const Key('chapter-one-badge'),
            child: ListTile(
              leading: Icon(badge ? Icons.emoji_events : Icons.lock_outline),
              title: Text(
                badge
                    ? '已获得徽章：$chapterOneBadgeName'
                    : '依次通关 P1 → P4，解锁徽章「$chapterOneBadgeName」',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
