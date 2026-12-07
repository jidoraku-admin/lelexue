// hub 调用的数学入口（#3、#191；契约见 #23 / #141 第 2 节）。
// 进入后可选第 1 单元「观察物体」，含 k001–k006 全部关卡。
// 独立运行的 main.dart 保留，不受影响；hub 注册表由共通负责登记。
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'mastery/mastery_tracker.dart';
import 'unlock/island1_intro.dart';
import 'unlock/island_entry_page.dart';
import 'unlock/island_unlock.dart';
import 'unit01/unit01_loader.dart';
import 'xp/xp_ledger.dart';

/// hub 调用的学科入口。只接收 [userId] 与 [subject]，返回时调用 [onExit]。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
}) {
  return MathEntry(
    userId: userId,
    onExit: onExit,
    // hub 引用数学包时必须用包路径，否则第 1 单元读取失败（#191）。
    loadUnit01Source: () => rootBundle.loadString(unit01PackageAssetPath),
  );
}

class MathEntry extends StatefulWidget {
  const MathEntry({
    super.key,
    required this.userId,
    required this.onExit,
    this.loadUnit01Source,
    this.playIsland1Intro = true,
  });

  final UserId userId;
  final VoidCallback onExit;

  /// 第 1 单元数据读取方式；测试时可替换。
  final Future<String> Function()? loadUnit01Source;

  /// 首次进入第 1 岛时播放入岛过场（MA-02-c，可跳过）；测试可关闭。
  final bool playIsland1Intro;

  @override
  State<MathEntry> createState() => _MathEntryState();
}

class _MathEntryState extends State<MathEntry> {
  // 经验与等级（#191）：仅本次会话内累计，持久化待数据平台接入。
  final XpLedger _ledger = XpLedger();
  bool _introPlayed = false;

  void _openUnit01() {
    final nav = Navigator.of(context);
    void openUnit() => nav.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('第 1 单元 观察物体')),
          body: Unit01Loader(
            loadSource: widget.loadUnit01Source,
            onMasteryDrafts: _onMasteryDrafts,
          ),
        ),
      ),
    );
    if (!widget.playIsland1Intro || _introPlayed) {
      openUnit();
      return;
    }
    _introPlayed = true;
    // 过场播完或跳过后关闭过场，进入单元页。
    nav.push(
      MaterialPageRoute(
        builder: (_) => Island1IntroPage(
          onDone: () {
            nav.pop();
            openUnit();
          },
        ),
      ),
    );
  }

  // 岛屿解锁门槛（占位，见 unlock/island_unlock.dart）。
  static const _unlocks = IslandUnlockTable();

  void _onMasteryDrafts(List<MasteryDraft> drafts) {
    final before = _unlocks.unlockedAt(_ledger.level);
    setState(() => _ledger.award(drafts));
    // 等级只增不减，新开放的岛只提示一次。
    final opened = _unlocks
        .unlockedAt(_ledger.level)
        .difference(before)
        .where((n) => n != 1);
    if (opened.isNotEmpty) {
      final names = mathIslands
          .where((i) => opened.contains(i.number))
          .map((i) => '第 ${i.number} 岛 ${i.name}')
          .join('、');
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          key: const Key('island-opened-toast'),
          content: Text('新岛屿已开放：$names'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final onExit = widget.onExit;
    return Scaffold(
      appBar: AppBar(
        title: const Text('乐乐学·数学'),
        leading: IconButton(
          key: const Key('math-exit'),
          icon: const Icon(Icons.arrow_back),
          onPressed: onExit,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '等级 ${_ledger.level}｜经验 ${_ledger.xp}',
            key: const Key('math-level'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('math-unit01'),
            onPressed: _openUnit01,
            child: const Text('第 1 单元 观察物体（6 关）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('math-island-2'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => IslandEntryPage(
                  island: mathIslands.firstWhere((i) => i.number == 2),
                  level: _ledger.level,
                  table: _unlocks,
                ),
              ),
            ),
            child: Text(
              _unlocks.isUnlocked(2, _ledger.level)
                  ? '第 2 岛 混合运算'
                  : '第 2 岛 混合运算（升到 ${_unlocks.levelFor(2)} 级开放）',
            ),
          ),
        ],
      ),
    );
  }
}
