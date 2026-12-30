// 配图渲染工具：设环境变量 FIG_OUT=输出目录 才运行（平时跳过）。
// 用随包字体把每张图在手机、宽屏两种宽度下画成 PNG，供肉眼和不看代码的子任务核对。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'figure_scenarios.dart';

Future<void> _loadFonts() async {
  final l = FontLoader('packages/shared/NotoSansSC');
  for (final f in [
    '../../packages/shared/assets/fonts/NotoSansSC-Regular-subset.ttf',
    '../../packages/shared/assets/fonts/NotoSansSC-Bold-subset.ttf',
  ]) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
  final ic = FontLoader('MaterialIcons');
  ic.addFont(
    Future.value(
      ByteData.sublistView(
        File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync(),
      ),
    ),
  );
  await ic.load();
}

void main() {
  final out = Platform.environment['FIG_OUT'];
  final only = Platform.environment['FIG_ONLY'];
  testWidgets('render figures', (tester) async {
    await _loadFonts();
    for (final s in figureScenarios()) {
      if (only != null && !s.name.contains(only)) continue;
      for (final phone in [false, true]) {
        final size = phone ? const Size(390, 640) : const Size(900, 560);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(fontFamily: 'packages/shared/NotoSansSC'),
              home: Scaffold(
                backgroundColor: Colors.white,
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SingleChildScrollView(child: s.build()),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (s.act != null) await s.act!(tester);
        await tester.pump(const Duration(milliseconds: 700));
        final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await tester.runAsync(() => b.toImage(pixelRatio: 2));
        final bytes = await tester.runAsync(
          () => img!.toByteData(format: ui.ImageByteFormat.png),
        );
        final f = File('$out/${s.name}_${phone ? 'phone' : 'wide'}.png');
        f.createSync(recursive: true);
        f.writeAsBytesSync(bytes!.buffer.asUint8List());
      }
    }
  }, skip: out == null);
}
