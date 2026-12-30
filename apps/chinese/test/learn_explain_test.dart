import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/explain_loader.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

/// CH-88：「学」页接入共通讲解播放器（缺片文字兜底）与宽屏版心。
void main() {
  final explain = parseChineseExplain(
    jsonDecode(
      File('$testVolumeDir/chinese-explain-clips.json').readAsStringSync(),
    ) as Map<String, dynamic>,
  );
  final unit1 = UnitLearn.fromJson(
    jsonDecode(
      File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>,
  );

  test('26 课各有讲解，三问不空，成片占位不可播放', () {
    expect(explain.length, 26);
    for (final e in explain.values) {
      expect(e.script.what, isNotEmpty);
      expect(e.playableClip, isNull);
    }
  });

  Future<void> pump(
    WidgetTester t,
    Size size, {
    bool withExplain = true,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          lesson: unit1.forLesson(1)!,
          explain: withExplain ? explain[1] : null,
          onComplete: () {},
        ),
      ),
    );
    await t.pump();
  }

  testWidgets('第一屏显示讲解，缺片时是文字讲解', (t) async {
    await pump(t, const Size(390, 800));
    expect(find.byKey(const ValueKey('learn-explain')), findsOneWidget);
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    expect(find.text('是什么'), findsOneWidget);
  });

  testWidgets('没有讲解数据时不显示讲解块', (t) async {
    await pump(t, const Size(390, 800), withExplain: false);
    expect(find.byKey(const ValueKey('learn-explain')), findsNothing);
  });

  testWidgets('1280 宽内容居中并放大', (t) async {
    await pump(t, const Size(1280, 800));
    final r = t.getRect(find.byKey(const ValueKey('learn-screen-0')));
    // 版心居中：左右留白相等且不贴边（learn-screen-0 含内边距，实测左缘 76）。
    expect(r.left, greaterThan(60));
    expect((r.left - (1280 - r.right)).abs(), lessThan(1));
    final scaler = MediaQuery.of(
      t.element(find.byKey(const ValueKey('learn-explain'))),
    ).textScaler;
    expect(scaler.scale(10), 12.5);
  });
}
