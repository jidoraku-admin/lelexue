// 第 1 单元题目加载（#3）：读取资源文件后交给作答界面。
// main.dart 与 hub 入口（entry.dart）共用。
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'items_loader.dart';
import 'judge.dart';
import '../mastery/mastery_tracker.dart';
import 'rest_reminder.dart';
import 'unit01_page.dart';

const String unit01AssetPath = 'assets/data/math-g3-unit01-items.json';

/// hub 作为依赖引用数学包时，资源需按包路径读取（#191 预审修正）。
const String unit01PackageAssetPath = 'packages/lelexue_math/$unit01AssetPath';

class Unit01Loader extends StatefulWidget {
  const Unit01Loader({super.key, this.loadSource, this.onMasteryDrafts});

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
    final source =
        await (widget.loadSource ??
            () => rootBundle.loadString(unit01AssetPath))();
    return parseUnit01Items(source);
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
            onMasteryDrafts: widget.onMasteryDrafts,
          ),
        );
      },
    );
  }
}
