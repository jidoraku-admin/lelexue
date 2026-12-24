import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/p4_frame_page.dart';
import 'package:material_ui/material_ui.dart';

import '../support/ch01_fixture.dart';
import '../support/lamp_texts_fixture.dart';

// PH-IN-41：P2/P3/P4 页与选择关卡页 390/1280 宽冒烟；P2 玩到结算页。
void main() {
  const sizes = {'390': Size(390, 844), '1280': Size(1280, 800)};

  void expectNotBlank(WidgetTester t) {
    expect(t.takeException(), isNull);
    final texts = t
        .widgetList<Text>(find.byType(Text))
        .where(
          (w) => (w.data ?? w.textSpan?.toPlainText() ?? '').trim().isNotEmpty,
        );
    expect(texts, isNotEmpty, reason: '整屏没有任何文字');
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is ButtonStyleButton ||
            w is TextField ||
            w is InkWell ||
            w is GestureDetector,
      ),
      findsWidgets,
      reason: '没有可操作控件',
    );
  }

  final choiceAssets =
      Directory('assets/pep/g8a/data')
          .listSync()
          .whereType<File>()
          .map((f) => f.path)
          .where((p) => !p.contains('sublimation')) // 升华页类型不同，另有页面测试
          .where(
            (p) => RegExp(
              r'(ch0\d-[a-z-]*(concept|application)|ch01_application)\.json$',
            ).hasMatch(p),
          )
          .toList()
        ..sort();

  final pages = <String, Widget Function()>{
    'P2 速度页': () =>
        P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
    'P3 匀速页': () =>
        P3UniformPage(questions: p3UniformQuestions, source: p3PageSource),
    'P4 参照物页': () =>
        P4FramePage(questions: p4FrameQuestions, source: p4PageSource),
    for (final path in choiceAssets)
      '选择关卡 $path': () => ChoiceLevelPage(
        lampTexts: testLampTexts,
        level: ChoiceLevelLoader().parseLevel(File(path).readAsStringSync()),
      ),
  };

  for (final p in pages.entries) {
    for (final s in sizes.entries) {
      testWidgets('${p.key} @${s.key} 能打开且内容不为空', (t) async {
        await t.binding.setSurfaceSize(s.value);
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(MaterialApp(home: p.value()));
        await t.pump(const Duration(milliseconds: 300));
        expectNotBlank(t);
      });
    }
  }

  for (final s in sizes.entries) {
    testWidgets('P2 速度页 @${s.key} 玩到结算页', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
        ),
      );
      final total = p2SpeedQuestions.length;
      for (var i = 0; i < total; i++) {
        await t.ensureVisible(find.byKey(const Key('p2-measure-dist')));
        await t.tap(find.byKey(const Key('p2-measure-dist')));
        await t.ensureVisible(find.byKey(const Key('p2-measure-time')));
        await t.tap(find.byKey(const Key('p2-measure-time')));
        await t.pump();
        await t.enterText(
          find.byKey(const Key('p2-answer')),
          '${p2SpeedQuestions[i].trueSpeedMps.toStringAsPrecision(6)} m/s',
        );
        await t.tap(find.text('确认'));
        await t.pump();
        await t.tap(find.text('下一题'));
        await t.pump();
      }
      expect(find.textContaining('本关结束：答对 $total / $total'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
