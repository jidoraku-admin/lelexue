// 第 1 单元题目加载（#3）：读取资源文件后交给作答界面。
// main.dart 与 hub 入口（entry.dart）共用。
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared/mastery_loop.dart' show LessonSummary;
import 'package:shared/widgets/widgets.dart' show LessonScaffold, LxSkeleton;

import '../learn/learn_data.dart';
import 'items_loader.dart';
import 'judge.dart';
import '../mastery/mastery_tracker.dart';
import 'rest_reminder.dart';
import 'unit01_page.dart';
import '../units/unit_manifest.dart';

final String unit01AssetPath = unitSpecFor(1)!.dataFile!;

/// hub 作为依赖引用数学包时，资源需按包路径读取（#191 预审修正）。
final String unit01PackageAssetPath = packageAssetPath(unit01AssetPath);

/// 按单元号加载并作答（MA-30）；单元配置来自 [mathUnitManifest]。
/// 答对后自动进下一题的等待时长（MA-46-b）；测试可置空以手动点「下一题」。
Duration? mathAutoAdvanceDelay = const Duration(milliseconds: 1200);

/// 一组题数（MA-46-b：一组约 5 分钟，按每题约 30 秒取 10 题）；测试可置空。
int? mathGroupSize = 10;

class Unit01Loader extends StatefulWidget {
  const Unit01Loader({
    super.key,
    this.unitNo = 1,
    this.loadSource,
    this.loadAsset,
    this.onMasteryDrafts,
    this.applyOnly = false,
    this.guideOpening,
    this.learnLesson,
    this.onBackToLearn,
    this.initialIndex = 0,
    this.onPositionChanged,
    this.onItemResult,
    this.onItemAnswered,
    this.onSettled,
    this.onLessonSummary,
    this.initialApplyCorrect = 0,
    this.initialApplyTotal = 0,
    this.onApplyCarryChanged,
    this.lessonNo,
  });

  /// 课号（场景图与考点文字用）。
  final int? lessonNo;

  /// 应用挑战分局：前面各局累计的首次答对数、作答数，及变化回调（续做时不丢星）。
  final int initialApplyCorrect;
  final int initialApplyTotal;
  final void Function(int correct, int total)? onApplyCarryChanged;

  /// 每题首次作答回调（题号，是否答对），用于错题本（MA-46-e）。
  final void Function(String itemId, bool correct)? onItemResult;

  /// 每题首次作答后回调整题（题号 itemId 与知识点 kpId 分开，错题本用，MA-203）。
  final void Function(Unit01Item item, bool correct)? onItemAnswered;

  /// 课末按知识点的小结（MA-208）：上层据此登记 1/3/7/15 天复习。
  final void Function(LessonSummary summary)? onLessonSummary;

  /// 结算页出现时回调（参数＝是否应用挑战）。
  final void Function(bool applyPhase)? onSettled;

  /// 续做位置与保存回调（MA-46-b，A3）。
  final int initialIndex;
  final void Function(int index)? onPositionChanged;

  /// 本课学习数据与答错回链（MA-46-b）。
  final LearnLesson? learnLesson;
  final void Function(int screen)? onBackToLearn;

  /// 本课向导开场白（MA-44-a）。
  final String? guideOpening;

  /// 按课的应用挑战步骤（MA-43-c）：只读应用题文件，直接进入 2★ 作答。
  final bool applyOnly;

  /// 教材单元号，默认第 1 单元。
  final int unitNo;

  /// 读取数据全文；测试时可替换，默认读取 [unit01AssetPath]。
  final Future<String> Function()? loadSource;

  /// 按资源路径读取数据（题目与 2★ 应用题共用）；为空时先按包路径读、再按本包路径读。
  /// [loadSource] 优先用于题目文件。
  final Future<String> Function(String dataFile)? loadAsset;

  /// 新达到 1★ 的掌握草稿，交给上层计算经验（#191）。
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  State<Unit01Loader> createState() => _Unit01LoaderState();
}

/// 默认读取：hub 引用时资源在包路径下，独立运行时在本包路径下（两者都试）。
Future<String> loadMathAsset(String dataFile, {AssetBundle? bundle}) async {
  final b = bundle ?? rootBundle;
  try {
    return await b.loadString(packageAssetPath(dataFile));
  } catch (_) {
    return b.loadString(dataFile);
  }
}

class _Unit01LoaderState extends State<Unit01Loader> {
  late final Future<List<Unit01Item>> _items = _load();

  /// 2★ 应用题（MA-34）另行读取，不阻塞 1★ 题；读到后在结算页显示「应用挑战」入口。
  List<Unit01Item> _apply = const [];

  /// 同点备用题（MA-204/205）：答错回讲解后换这里的题；读不到就退回原来的补做原题。
  List<Unit01Item> _variants = const [];

  Future<void> _loadVariants(String dataFile, UnitSpec spec) async {
    if (widget.loadSource != null && widget.loadAsset == null) return;
    final file = dataFile.replaceFirst('-items.json', '-variants.json');
    if (file == dataFile) return;
    try {
      final read = widget.loadAsset ?? loadMathAsset;
      _variants = parseUnit01Items(
        await read(file),
        allowedGames: spec.allowedGames,
      );
    } catch (_) {
      // 没有备用题文件不影响作答。
    }
  }

  Future<List<Unit01Item>> _load() async {
    final spec = unitSpecFor(widget.unitNo);
    final file = spec?.dataFile;
    if (spec == null || file == null) {
      throw StateError('第 ${widget.unitNo} 单元尚无题目数据');
    }
    final read = widget.loadAsset ?? loadMathAsset;
    if (widget.applyOnly) {
      final applyFile = spec.applyDataFile;
      if (applyFile == null) {
        throw StateError('第 ${widget.unitNo} 单元尚无应用题数据');
      }
      final apply = parseUnit01Items(
        await read(applyFile),
        allowedGames: spec.allowedGames,
      );
      _apply = apply;
      // 应用挑战、闯也要有同点备用题：答错回讲解后换题（与基础练习口径一致）。
      await _loadVariants(file, spec);
      return apply;
    }
    final source = await (widget.loadSource ?? () => read(file))();
    await _loadVariants(file, spec);
    _loadApply(spec);
    return parseUnit01Items(source, allowedGames: spec.allowedGames);
  }

  Future<void> _loadApply(UnitSpec spec) async {
    final applyFile = spec.applyDataFile;
    // 只注入题目读取方式（旧测试）时不读应用题。
    if (applyFile == null ||
        (widget.loadSource != null && widget.loadAsset == null)) {
      return;
    }
    try {
      final read = widget.loadAsset ?? loadMathAsset;
      final apply = parseUnit01Items(
        await read(applyFile),
        allowedGames: spec.allowedGames,
      );
      if (mounted) setState(() => _apply = apply);
    } catch (_) {
      // 读取失败不影响 1★ 题。
    }
  }

  Widget _loadingFrame(BuildContext context, Widget body) => LessonScaffold(
    subject: 'math',
    title: '加载题目',
    onClose: () => Navigator.of(context).maybePop(),
    body: body,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Unit01Item>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _loadingFrame(
            context,
            Center(child: Text('题目数据读取失败：${snapshot.error}')),
          );
        }
        if (!snapshot.hasData) {
          return _loadingFrame(
            context,
            const Center(
              child: LxSkeleton(delay: Duration.zero, height: 120, width: 240),
            ),
          );
        }
        return RestReminderBanner(
          child: Unit01Page(
            items: snapshot.data!,
            applyItems: _apply,
            variantItems: _variants,
            onLessonSummary: widget.onLessonSummary,
            initialApplyCorrect: widget.initialApplyCorrect,
            initialApplyTotal: widget.initialApplyTotal,
            onApplyCarryChanged: widget.onApplyCarryChanged,
            startInApply: widget.applyOnly,
            guideOpening: widget.guideOpening,
            learnLesson: widget.learnLesson,
            autoAdvanceDelay: mathAutoAdvanceDelay,
            initialIndex: widget.initialIndex,
            onPositionChanged: widget.onPositionChanged,
            groupSize: mathGroupSize,
            onBackToLearn: widget.onBackToLearn,
            spec: unitSpecFor(widget.unitNo),
            onMasteryDrafts: widget.onMasteryDrafts,
            onItemResult: widget.onItemResult,
            onItemAnswered: widget.onItemAnswered,
            onSettled: widget.onSettled,
            lessonNo: widget.lessonNo,
          ),
        );
      },
    );
  }
}
