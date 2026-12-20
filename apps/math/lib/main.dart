// 乐乐学数学：第 1 单元「观察物体」独立运行入口（#3）。
// 题目与单元清单来自目录数据（assets/editions.json 指向的 catalog.json）。
// hub 内的入口见 entry.dart。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxTheme;

import 'catalog/math_catalog.dart';
import 'entry.dart' show MathCatalogGate;
import 'unit01/unit01_loader.dart';
import 'units/unit_manifest.dart';

void main() {
  runApp(const LelexueMathApp());
}

class LelexueMathApp extends StatelessWidget {
  const LelexueMathApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '乐乐学 数学',
      debugShowCheckedModeBanner: false,
      theme: LxTheme.theme(),
      home: Scaffold(
        // 标题取自目录数据，不写死单元名。
        appBar: AppBar(title: const _CatalogTitle()),
        body: const MathCatalogGate(child: Unit01Loader()),
      ),
    );
  }
}

/// 本地调试入口的标题：目录装好后取第 1 单元的入口文案。
class _CatalogTitle extends StatelessWidget {
  const _CatalogTitle();

  @override
  Widget build(BuildContext context) {
    if (!MathCatalogRegistry.isInstalled) return const Text('乐乐学 数学');
    return Text(mathUnitManifest.first.entryText.split('（').first);
  }
}
