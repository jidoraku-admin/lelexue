// 第 1 单元题目加载（#3）：读取资源文件后交给作答界面。
// main.dart 与 hub 入口（entry.dart）共用。
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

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
class Unit01Loader extends StatefulWidget {
  const Unit01Loader({
    super.key,
    this.unitNo = 1,
    this.loadSource,
    this.loadAsset,
    this.onMasteryDrafts,
    this.knowledgePoints,
    this.applyOnly = false,
  });

  /// 按课筛选（MA-43-c）：只保留这些完整知识点编码的题；为空表示整单元。
  final Set<String>? knowledgePoints;

  /// 只做应用题（2★）步骤：题目取单元应用题文件，直接进入应用挑战。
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
Future<String> loadMathAsset(String dataFile) async {
  try {
    return await rootBundle.loadString(packageAssetPath(dataFile));
  } catch (_) {
    return rootBundle.loadString(dataFile);
  }
}

class _Unit01LoaderState extends State<Unit01Loader> {
  late final Future<List<Unit01Item>> _items = _load();

  /// 2★ 应用题（MA-34）另行读取，不阻塞 1★ 题；读到后在结算页显示「应用挑战」入口。
  List<Unit01Item> _apply = const [];

  Future<List<Unit01Item>> _load() async {
    final spec = unitSpecFor(widget.unitNo);
    final file = spec?.dataFile;
    if (spec == null || file == null) {
      throw StateError('第 ${widget.unitNo} 单元尚无题目数据');
    }
    final read = widget.loadAsset ?? loadMathAsset;
    final kps = widget.knowledgePoints;
    List<Unit01Item> pick(List<Unit01Item> all) => kps == null
        ? all
        : [
            for (final i in all)
              if (kps.contains(i.id)) i,
          ];
    if (widget.applyOnly) {
      final applyFile = spec.applyDataFile;
      if (applyFile == null) return const [];
      return pick(
        parseUnit01Items(
          await read(applyFile),
          allowedGames: spec.allowedGames,
        ),
      );
    }
    final source = await (widget.loadSource ?? () => read(file))();
    // 按课进入时 1★ 步骤不带应用挑战入口，应用题是课页上单独的步骤。
    if (kps == null) _loadApply(spec);
    return pick(parseUnit01Items(source, allowedGames: spec.allowedGames));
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Unit01Item>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('题目数据读取失败：${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return const Center(
            child: Text('这一课的题目正在补充中，先去别的课看看吧。', key: Key('lesson-empty')),
          );
        }
        return RestReminderBanner(
          child: Unit01Page(
            items: widget.applyOnly ? const [] : snapshot.data!,
            applyItems: widget.applyOnly ? snapshot.data! : _apply,
            startInApply: widget.applyOnly,
            spec: unitSpecFor(widget.unitNo),
            onMasteryDrafts: widget.onMasteryDrafts,
          ),
        );
      },
    );
  }
}
