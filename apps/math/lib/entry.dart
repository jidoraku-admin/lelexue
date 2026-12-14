// hub 调用的数学入口（#3、#191；契约见 #23 / #141 第 2 节）。
// 进入后可选第 1 单元「观察物体」，含 k001–k006 全部关卡。
// 独立运行的 main.dart 保留，不受影响；hub 注册表由共通负责登记。
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';

import 'build/angle_page.dart';
import 'build/build_page.dart';
import 'build/fraction_page.dart';
import 'build/length_page.dart';
import 'build/occlusion_page.dart';
import 'mastery/mastery_publisher.dart';
import 'mastery/mastery_tracker.dart';
import 'progress/math_progress.dart';
import 'unlock/island1_intro.dart';
import 'unlock/island2_unlock.dart';
import 'unlock/island_entry_page.dart';
import 'unlock/island_unlock.dart';
import 'unlock/tool_unlock.dart';
import 'tools/tool_pages.dart';
import 'lesson/lesson_pages.dart';
import 'unit01/unit01_loader.dart';
import 'units/lesson_manifest.dart';
import 'units/unit_manifest.dart';
import 'xp/xp_effects.dart';
import 'xp/xp_ledger.dart';

/// hub 调用的学科入口。只接收 [userId] 与 [subject]，返回时调用 [onExit]。
/// 可选 [stage] 为学生资料中的学段（0029 第 3 条）；null 表示用学科自身起步学段。当前不改变内容（S-19-c）。
Widget buildSubjectEntry({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
}) {
  return MathEntry(
    userId: userId,
    // S-47-a：经共通持有者取存储；hub 启动时注入持久化实现，重启不清空，未注入时回退内存。
    storage: ProgressStorageHolder.current,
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
    this.loadAsset,
    this.loadBuildSource,
    this.loadOcclusionSource,
    this.loadLengthSource,
    this.loadFractionSource,
    this.loadAngleSource,
    this.storage,
    this.masterySender,
    this.playIsland1Intro = true,
    this.playIsland2Unlock = true,
  });

  final UserId userId;
  final VoidCallback onExit;

  /// 进度存储（MA-12-a）；为空则不持久化。
  final ProgressStorage? storage;

  /// 掌握事件发布函数（MA-26）；由数据平台接入后传入，为空则不发布。
  final MasteryPublisherSender? masterySender;

  /// 第 1 单元数据读取方式；测试时可替换。
  final Future<String> Function()? loadUnit01Source;

  /// 各单元题目与 2★ 应用题的读取方式（按资源路径）；为空时用包内资源。测试可替换。
  final Future<String> Function(String dataFile)? loadAsset;

  /// 方块搭建题数据读取方式（MA-13）；为空则用包内资源。
  final Future<String> Function()? loadBuildSource;

  /// B3 找被挡住方块题数据读取方式（MA-13）；为空则用包内资源。
  final Future<String> Function()? loadOcclusionSource;

  /// B4 条块搭长度题数据读取方式（MA-13）；为空则用包内资源。
  final Future<String> Function()? loadLengthSource;

  /// B5 分块拼分数题数据读取方式（MA-13）；为空则用包内资源。
  final Future<String> Function()? loadFractionSource;

  /// B6 角卡拼搭题数据读取方式（MA-13）；为空则用包内资源。
  final Future<String> Function()? loadAngleSource;

  /// 首次进入第 1 岛时播放入岛过场（MA-02-c，可跳过）；测试可关闭。
  final bool playIsland1Intro;

  /// 第 2 岛首次开放时，升级特效结束后播放解锁过场（MA-10-c，可跳过）；测试可关闭。
  final bool playIsland2Unlock;

  @override
  State<MathEntry> createState() => _MathEntryState();
}

class _MathEntryState extends State<MathEntry> {
  // 经验与等级（#191）：按 UserId 从存储恢复，获得经验后写回（MA-12-a）。
  XpLedger _ledger = XpLedger();
  MathProgressRepository? _repo;
  MasteryPublisher? _publisher;
  bool _introPlayed = false;

  @override
  void initState() {
    super.initState();
    final sender = widget.masterySender;
    if (sender != null) {
      _publisher = MasteryPublisher(userId: widget.userId, sender: sender);
    }
    final storage = widget.storage;
    if (storage == null) return;
    final repo = MathProgressRepository(storage, userId: widget.userId);
    _repo = repo;
    repo.load().then((p) {
      // 读取期间若已有新经验，以内存为准，避免覆盖。
      if (!mounted || _ledger.xp > 0) return;
      setState(() => _ledger = p.toLedger());
    });
  }

  void _openUnit(UnitSpec spec) {
    final nav = Navigator.of(context);
    // MA-43-c：单元 → 课 → 该课的掌握步骤；题目按课筛选。
    void openUnit() => nav.push(
      MaterialPageRoute(
        builder: (_) => UnitLessonsPage(
          unitNo: spec.unitNo,
          awarded: () => _ledger.awardedKeys,
          changes: _progressChanged,
          unlockAll: mathUnlockAll,
          actions: [if (spec.tool != null) _toolButton(spec)],
          onOpenLesson: (l) => _openLesson(spec, l),
          onOpenWholeUnit: () => _openWholeUnit(spec),
        ),
      ),
    );
    if (spec.unitNo != 1 || !widget.playIsland1Intro || _introPlayed) {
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

  // 进度变化通知：课页星级随经验发放刷新。
  final ValueNotifier<int> _progressChanged = ValueNotifier(0);

  Future<String> _readAsset(String f) => (widget.loadAsset ?? loadMathAsset)(f);

  void _openWholeUnit(UnitSpec spec) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text('${mathUnitLabel(spec.unitNo)} ${spec.title}'),
          ),
          body: Unit01Loader(
            unitNo: spec.unitNo,
            // 第 1 单元可由 hub 注入读取方式；其他单元按清单的数据文件读取。
            loadSource: spec.unitNo == 1 ? widget.loadUnit01Source : null,
            loadAsset: widget.loadAsset ?? loadMathAsset,
            onMasteryDrafts: _onMasteryDrafts,
          ),
        ),
      ),
    );
  }

  void _openLesson(UnitSpec spec, LessonSpec l) {
    final nav = Navigator.of(context);
    void play(bool apply) => nav.push(
      MaterialPageRoute(
        builder: (_) => LessonPlayPage(
          lesson: l,
          apply: apply,
          loadAsset: _readAsset,
          loadUnit01Source: widget.loadUnit01Source,
          onMasteryDrafts: _onMasteryDrafts,
        ),
      ),
    );
    nav.push(
      MaterialPageRoute(
        builder: (_) => LessonPage(
          lesson: l,
          awarded: () => _ledger.awardedKeys,
          changes: _progressChanged,
          loadAsset: _readAsset,
          loadUnit01Source: widget.loadUnit01Source,
          onOpenObserve: () => play(false),
          onOpenApply: () => play(true),
          onOpenBuild: (b) => switch (b) {
            BuildStep.build => _openBuildPractice(),
            BuildStep.occlusion => _openOcclusionPractice(),
            BuildStep.length => _openLengthPractice(),
            BuildStep.angle => _openAnglePractice(),
            BuildStep.fraction => _openFractionPractice(),
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _progressChanged.dispose();
    super.dispose();
  }

  // MA-40-a：关卡内的工具入口；未开放时提示升级条件，不进入。
  Widget _toolButton(UnitSpec spec) {
    const table = ToolUnlockTable();
    final tool = spec.tool!;
    final st = table.statusFor(spec.unitNo, _ledger.level);
    final open = st == null || st.unlocked;
    return IconButton(
      key: Key('tool-button-${spec.unitNo}'),
      tooltip: open ? tool.name : st.lockedHint,
      icon: Icon(open ? Icons.handyman : Icons.lock),
      onPressed: () {
        final cur = table.statusFor(spec.unitNo, _ledger.level);
        if (cur != null && !cur.unlocked) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              key: const Key('tool-locked-toast'),
              content: Text('${tool.name}：${cur.lockedHint}'),
            ),
          );
          return;
        }
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => ToolPage(tool: tool)));
      },
    );
  }

  // MA-13：第 1 单元方块搭建练习分支，与选择题共用单元进度，不另设门槛（0045）。
  void _openBuildPractice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('方块搭建')),
          body: BuildPracticeLoader(
            loadSource:
                widget.loadBuildSource ??
                () => rootBundle.loadString(
                  packageAssetPath(buildItemsAssetPath),
                ),
            onMasteryDrafts: _onMasteryDrafts,
          ),
        ),
      ),
    );
  }

  void _openOcclusionPractice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('找出被挡住的方块')),
          body: OcclusionPracticeLoader(
            loadSource:
                widget.loadOcclusionSource ??
                () => rootBundle.loadString(
                  packageAssetPath(occlusionItemsAssetPath),
                ),
            onMasteryDrafts: _onMasteryDrafts,
          ),
        ),
      ),
    );
  }

  void _openLengthPractice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('条块搭长度')),
          body: LengthPracticeLoader(
            loadSource:
                widget.loadLengthSource ??
                () => rootBundle.loadString(
                  packageAssetPath(lengthItemsAssetPath),
                ),
            onMasteryDrafts: _onMasteryDrafts,
          ),
        ),
      ),
    );
  }

  void _openFractionPractice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('分块拼分数')),
          body: FractionPracticeLoader(
            loadSource:
                widget.loadFractionSource ??
                () => rootBundle.loadString(
                  packageAssetPath(fractionItemsAssetPath),
                ),
            onMasteryDrafts: _onMasteryDrafts,
          ),
        ),
      ),
    );
  }

  void _openAnglePractice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('角卡拼搭')),
          body: AnglePracticeLoader(
            loadSource:
                widget.loadAngleSource ??
                () => rootBundle.loadString(
                  packageAssetPath(angleItemsAssetPath),
                ),
            onMasteryDrafts: _onMasteryDrafts,
          ),
        ),
      ),
    );
  }

  // 特效 A：获得经验飘字，盖在当前页面上，不拦截操作，约 1.5 秒后移除。
  void _showXpGain(int gained) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) =>
          XpGainEffect(gained: gained, onDone: () => entry.remove()),
    );
    overlay.insert(entry);
  }

  // 特效 B：升级（约 4 秒，可跳过），压在当前页面之上，结束后回到原页面。
  void _showLevelUp(int level, {bool thenUnlock2 = false}) {
    final nav = Navigator.maybeOf(context, rootNavigator: true);
    if (nav == null) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => LevelUpPage(
          level: level,
          onDone: () {
            nav.pop();
            if (thenUnlock2) _showIsland2Unlock(nav);
          },
        ),
      ),
    );
  }

  // MA-10-c：升级特效结束后播放第 2 岛解锁过场，结束回到入口页（按钮已为可点击态）。
  void _showIsland2Unlock(NavigatorState nav) {
    nav.push(
      MaterialPageRoute(
        builder: (_) => Island2UnlockPage(
          neededLevel: _unlocks.levelFor(2),
          onDone: () => nav.pop(),
        ),
      ),
    );
  }

  // 岛屿解锁门槛（占位，见 unlock/island_unlock.dart）。
  static const _unlocks = IslandUnlockTable();

  // 已开放且有题目数据的岛直接进入关卡（MA-22 二：第 2 岛按数据解锁并可进入）；
  // 未开放时显示锁定页（升到 N 级开放）。
  void _openIsland(UnitSpec u) {
    if (_unlocks.isUnlocked(u.unitNo, _ledger.level) && u.hasData) {
      _openUnit(u);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IslandEntryPage(
          island: mathIslands.firstWhere((i) => i.number == u.unitNo),
          level: _ledger.level,
          table: _unlocks,
        ),
      ),
    );
  }

  void _onMasteryDrafts(List<MasteryDraft> drafts) {
    _publisher?.enqueue(drafts);
    _publisher?.flush();
    final before = _unlocks.unlockedAt(_ledger.level);
    final levelBefore = _ledger.level;
    var gained = 0;
    setState(() => gained = _ledger.award(drafts));
    _progressChanged.value++;
    if (gained > 0) _repo?.save(_ledger);
    if (gained > 0) _showXpGain(gained);
    // 等级只增不减，新开放的岛只提示一次。
    final opened = _unlocks
        .unlockedAt(_ledger.level)
        .difference(before)
        .where((n) => n != 1);
    final unlock2 = widget.playIsland2Unlock && opened.contains(2);
    if (_ledger.level > levelBefore) {
      _showLevelUp(_ledger.level, thenUnlock2: unlock2);
    } else if (unlock2) {
      final nav = Navigator.maybeOf(context, rootNavigator: true);
      if (nav != null) _showIsland2Unlock(nav);
    }
    if (opened.isNotEmpty) {
      final names = mathIslands
          .where((i) => opened.contains(i.number))
          .map((i) => '${mathUnitLabel(i.number)} ${i.name}')
          .join('、');
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          key: const Key('island-opened-toast'),
          content: Text('新单元已开放：$names'),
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
          const SizedBox(height: 8),
          XpBar(progress: xpProgress(_ledger.xp, _ledger.config.xpPerLevel)),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('math-unit01'),
            onPressed: () => _openUnit(unitSpecFor(1)!),
            child: Text(unitSpecFor(1)!.entryText),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('math-build-practice'),
            onPressed: _openBuildPractice,
            child: const Text('方块搭建练习（第一单元）'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('math-occlusion-practice'),
            onPressed: _openOcclusionPractice,
            child: const Text('找出被挡住的方块（第一单元）'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('math-length-practice'),
            onPressed: _openLengthPractice,
            child: const Text('条块搭长度（第三单元）'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('math-fraction-practice'),
            onPressed: _openFractionPractice,
            child: const Text('分块拼分数（第六单元）'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('math-angle-practice'),
            onPressed: _openAnglePractice,
            child: const Text('角卡拼搭（第五单元）'),
          ),
          const SizedBox(height: 12),
          for (final u in mathUnitManifest.where((u) => u.unitNo > 1)) ...[
            ElevatedButton(
              key: Key('math-island-${u.unitNo}'),
              onPressed: () => _openIsland(u),
              child: Text(
                _unlocks.isUnlocked(u.unitNo, _ledger.level)
                    ? '${mathUnitLabel(u.unitNo)} ${u.title}'
                    : '${mathUnitLabel(u.unitNo)} ${u.title}（升到 ${_unlocks.levelFor(u.unitNo)} 级开放）',
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
