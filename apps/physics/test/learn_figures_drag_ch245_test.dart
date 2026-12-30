// 第 2、4、5 章「动手试」可拖图：拖滑块，读数与图一起变；读数与课本关系一致；360 宽不溢出。
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/figures/ch245_drag.dart';
import 'package:lelexue_physics/learn/figures/fig_geom.dart';

Future<void> _pump(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(360, 700);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: w)),
    ),
  );
  await t.pumpAndSettle();
}

String _readout(WidgetTester t, String id) => t
    .widget<Text>(find.descendant(of: find.byKey(Key('$id-readout')), matching: find.byType(Text)))
    .data!;

void main() {
  test('读数文字', () {
    expect(reflectionReadout(30), contains('入射角 30°，反射角 30°'));
    expect(refractionReadout(40), contains('折射角小于入射角'));
    expect(lensReadout(30), contains('倒立、缩小的实像'));
    expect(lensReadout(15), contains('倒立、放大的实像'));
    expect(lensReadout(10), contains('不成像'));
    expect(lensReadout(6), contains('正立、放大的虚像'));
    expect(mirrorReadout(80), contains('物到镜面 8 格，像到镜面 8 格'));
    expect(waveReadout(5, 2), contains('1 秒内振动 5 次'));
    expect(waveReadout(1, 0), contains('音调低'));
  });

  test('滑块取值范围', () {
    expect(dragAngle(0), 10);
    expect(dragAngle(1), 80);
    expect(dragLensU(0), 5);
    expect(dragLensU(1), 45);
    expect(dragHz(0), 1);
    expect(dragHz(1), 6);
    expect(refractAngle(dragAngle(1), kNAir, kNWater)!, lessThan(dragAngle(1)));
  });

  for (final c in <(String, String, Widget Function())>[
    ('drag-ref', '反射角', reflectionDragFig),
    ('drag-rf', '折射角', refractionDragFig),
    ('drag-mir', '像到镜面', mirrorDragFig),
    ('drag-lens', '物距', lensDragFig),
    ('drag-wave', '频率', () => const WaveDragFig()),
  ]) {
    testWidgets('${c.$1}：拖动滑块读数变化，360 宽不溢出', (t) async {
      await _pump(t, c.$3());
      expect(t.takeException(), isNull);
      final before = _readout(t, c.$1);
      expect(before, contains(c.$2));
      await t.drag(find.byKey(Key('${c.$1}-slider')), const Offset(120, 0));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(_readout(t, c.$1), isNot(before));
    });
  }

  testWidgets('波形：换振幅按钮，读数里的振幅跟着变', (t) async {
    await _pump(t, const WaveDragFig());
    expect(_readout(t, 'drag-wave'), contains('振幅中'));
    await t.tap(find.byKey(const Key('drag-wave-amp-2')));
    await t.pump();
    expect(_readout(t, 'drag-wave'), contains('振幅大'));
  });
}
