// hub 调用的数学入口（#3、#191、#241；契约见 #23 / #141 第 2 节）。
// 进入后可选第 1 单元「观察物体」，含 k001–k006 全部关卡。
// 第 2 岛「混合运算」按等级解锁（#241 推荐方案）：未开放时显示「升到 N 级开放」，解锁后只开放入口页。
// 独立运行的 main.dart 保留，不受影响；hub 注册表由共通负责登记。
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'mastery/mastery_tracker.dart';
import 'unit01/unit01_loader.dart';
import 'unlock/island_intro_page.dart';
import 'unlock/island_unlock.dart';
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
    this.ledger,
    this.unlockTable = const IslandUnlockTable(),
  });

  final UserId userId;
  final VoidCallback onExit;

  /// 第 1 单元数据读取方式；测试时可替换。
  final Future<String> Function()? loadUnit01Source;

  /// 经验账本；测试时可注入已有经验的账本。
  final XpLedger? ledger;

  /// 岛屿解锁表（占位配置，#241）。
  final IslandUnlockTable unlockTable;

  @override
  State<MathEntry> createState() => _MathEntryState();
}

class _MathEntryState extends State<MathEntry> {
  // 经验与等级（#191）：仅本次会话内累计，持久化待数据平台接入。
  late final XpLedger _ledger = widget.ledger ?? XpLedger();

  // 已提示过「新岛屿已开放」的岛屿，每个岛只提示一次。
  late final Set<int> _announced =
      widget.unlockTable.openedIslands(_ledger.level).toSet();

  void _onMasteryDrafts(List<MasteryDraft> drafts) {
    setState(() => _ledger.award(drafts));
    final fresh = widget.unlockTable.newlyOpened(_announced, _ledger.level);
    if (fresh.isEmpty) return;
    _announced.addAll(fresh);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      const SnackBar(content: Text('新岛屿已开放')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onExit = widget.onExit;
    final table = widget.unlockTable;
    final island2 = mathIslands.firstWhere((i) => i.id == 2);
    final island2Open = table.isOpen(island2.id, _ledger.level);
    final island2Required = table.requiredLevelOf(island2.id);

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
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('第 1 单元 观察物体')),
                  body: Unit01Loader(
                    loadSource: widget.loadUnit01Source,
                    onMasteryDrafts: _onMasteryDrafts,
                  ),
                ),
              ),
            ),
            child: const Text('第 1 单元 观察物体（6 关）'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('math-island-2'),
            onPressed: island2Open
                ? () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => IslandIntroPage(island: island2),
                      ),
                    )
                : () => ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      SnackBar(
                        content: Text('升到 ${island2Required ?? '-'} 级开放'),
                      ),
                    ),
            child: Text(
              island2Open
                  ? '第 2 单元 混合运算（入口）'
                  : '第 2 单元 混合运算 · 升到 ${island2Required ?? '-'} 级开放',
            ),
          ),
        ],
      ),
    );
  }
}
