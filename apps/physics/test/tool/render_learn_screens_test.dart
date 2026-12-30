// ignore_for_file: avoid_print, curly_braces_in_flow_control_structures
// 学页截图工具：设环境变量 LEARN_OUT=输出目录 才运行（平时跳过）。
// 用随包中文字体，按手机和宽屏尺寸把每课的每一屏画成 PNG；LEARN_ONLY=ch01-l2 只画一课，LEARN_FIRST=1 只画第 1 屏。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_scene.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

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
        File(
          '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        ).readAsBytesSync(),
      ),
    ),
  );
  await ic.load();
}

void main() {
  final out = Platform.environment['LEARN_OUT'];
  final only = Platform.environment['LEARN_ONLY'];
  final first = Platform.environment['LEARN_FIRST'] == '1';
  final sizes =
      (Platform.environment['LEARN_SIZES'] ??
              '1905x840,1280x720,390x844,360x640')
          .split(',')
          .map((e) => e.split('x'))
          .map((e) => Size(double.parse(e[0]), double.parse(e[1])))
          .toList();
  testWidgets('render learn screens', (t) async {
    await _loadFonts();
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    final lessons = <LearnLesson>[
      for (var n = 1; n <= 6; n++)
        ...parseLearnChapter(
          File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
        ),
    ];
    Directory(out!).createSync(recursive: true);
    for (final size in sizes) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      for (final l in lessons) {
        if (only != null && l.lessonId != only) continue;
        for (var i = 0; i < l.screens.length; i++) {
          if (first && i > 0) break;
          final gk = GlobalKey();
          await t.pumpWidget(
            RepaintBoundary(
              key: gk,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ThemeData(fontFamily: 'packages/shared/NotoSansSC'),
                home: LearnLessonPage(
                  key: ValueKey('${l.lessonId}$i${size.width}'),
                  title: l.lessonId,
                  lesson: l,
                  texts: texts,
                  initialScreen: i,
                  simBuilder: (_) => const SizedBox(),
                ),
              ),
            ),
          );
          final sc = l.screens[i].scene;
          if (sc != null) {
            await t.runAsync(() async {
              final ctx = t.element(find.byType(LearnLessonPage));
              await precacheImage(AssetImage(learnScenePath(sc)), ctx);
            });
          }
          await t.pump(const Duration(milliseconds: 700));
          // 检查示意图没被底栏挡住：右栏或图的底边要在「上一屏/下一屏」按钮之上。
          final btn = find.byKey(const Key('learn-prev'));
          final fig = find.byKey(const Key('learn-wide-right'));
          if (btn.evaluate().isNotEmpty && fig.evaluate().isNotEmpty) {
            final fr = t.getRect(fig);
            final stackedW = fr.width > 450 && fr.width < 600 ? 560.0 : 400.0;
            final scale = fr.width / stackedW;
            if (scale < 1.0) {
              print(
                'SMALL ${l.lessonId}#${i + 1} ${size.width.toInt()}: scale ${scale.toStringAsFixed(2)}',
              );
            }
          }
          final ex = t.takeException();
          if (ex != null)
            print(
              'EXC ${l.lessonId}#${i + 1} ${size.width.toInt()}: ${ex.toString().split('\n').first}',
            );
          await t.runAsync(() async {
            final b =
                gk.currentContext!.findRenderObject() as RenderRepaintBoundary;
            final img = await b.toImage(pixelRatio: 1);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            File(
              '$out/${size.width.toInt()}x${size.height.toInt()}_${l.lessonId}_${(i + 1).toString().padLeft(2, '0')}.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        }
      }
    }
  }, skip: out == null);
}
