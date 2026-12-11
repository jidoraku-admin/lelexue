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
    this.onMasteryDrafts,
  });

  /// 教材单元号，默认第 1 单元。
  final int unitNo;

  /// 读取数据全文；测试时可替换，默认读取 [unit01AssetPath]。
  final Future<String> Function()? loadSource;

  /// 新达到 1★ 的掌握草稿，交给上层计算经验（#191）。
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;

  @override
  State<Unit01Loader> createState() => _Unit01LoaderState();
}

class _Unit01LoaderState extends State<Unit01Loader> {
  late final Future<List<Unit01Item>> _items = _load();

  Future<List<Unit01Item>> _load() async {
    final spec = unitSpecFor(widget.unitNo);
    final file = spec?.dataFile;
    if (spec == null || file == null) {
      throw StateError('第 ${widget.unitNo} 单元尚无题目数据');
    }
    final source =
        await (widget.loadSource ?? () => rootBundle.loadString(file))();
    return parseUnit01Items(source, allowedGames: spec.allowedGames);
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
        return RestReminderBanner(
          child: Unit01Page(
            items: snapshot.data!,
            spec: unitSpecFor(widget.unitNo),
            onMasteryDrafts: widget.onMasteryDrafts,
          ),
        );
      },
    );
  }
}
