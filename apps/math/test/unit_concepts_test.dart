// MA-32-b：第 2–7 单元概念动画（11 段）。
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/units/unit_concepts.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:lelexue_math/unlock/island1_intro.dart';
import 'package:material_ui/material_ui.dart';

String _src() {
  String item(String stem, String kp) =>
      '{"itemType":"math.observe_choice","knowledgePoints":["math.g3.v1.u02.$kp"],'
      '"stem":{"text":"$stem"},"options":[{"text":"A"},{"text":"B"}],'
      '"answer":{"kind":"choice","index":0}}';
  return '{"items":[${item('题一', 'k002')},${item('题二', 'k005')}]}';
}

void main() {
  test('清单键与动画段一一对应：共 11 段，每单元 _a/_b，第 7 单元仅 _a', () {
    expect(unitConcepts.length, 11);
    for (final u in mathUnitManifest.where((u) => u.unitNo >= 2)) {
      expect(u.conceptKeys, [
        for (final c in unitConcepts)
          if (c.unitNo == u.unitNo) c.key,
      ], reason: 'unit ${u.unitNo}');
      for (final k in u.conceptKeys) {
        expect(k, startsWith('u0${u.unitNo}_'));
        expect(unitConceptByKey(k), isNotNull);
      }
    }
    expect(unitSpecFor(7)!.conceptKeys, ['u07_pairing_a']);
    expect(unitSpecFor(1)!.conceptKeys, isEmpty);
    for (final c in unitConcepts) {
      expect(c.captions.length, 4, reason: c.key);
    }
  });

  test('服务已注册 11 段动画键', () {
    final s = buildMathAnimationService();
    for (final c in unitConcepts) {
      s.create(c.animationKey).dispose();
    }
  });

  test('题 id 映射：第 1 单元不受影响', () {
    expect(unitConceptForItem('math.g3.v1.u02.k002')!.key, 'u02_order_a');
    expect(unitConceptForItem('math.g3.v1.u02.k004')!.key, 'u02_paren_b');
    expect(unitConceptForItem('math.g3.v1.u01.k002'), isNull);
    expect(unitConceptForItem('math.g3.v1.u02.k010'), isNull);
  });

  testWidgets('每个镜头都能绘制（无异常）', (tester) async {
    for (var i = 0; i < 4; i++) {
      for (final f in [0.01, 0.5, 0.99]) {
        final rec = PictureRecorder();
        UnitConceptPainter((i + f) / 4)
            .paint(Canvas(rec), const Size(400, 600));
        rec.endRecording();
      }
    }
  });

  testWidgets('播放：逐镜字幕、播完回调一次；跳过回调一次；减少动态效果可播完', (tester) async {
    final c = unitConcepts.first;
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnitConceptAnimation(concept: c, onDone: () => done++),
        ),
      ),
    );
    expect(find.text(c.captions[0]), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text(c.captions[1]), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pump();
    expect(done, 1);

    done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnitConceptAnimation(
            key: UniqueKey(),
            concept: c,
            onDone: () => done++,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('unit-concept-skip')));
    await tester.pump();
    expect(done, 1);

    done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: UnitConceptAnimation(
              key: UniqueKey(),
              concept: c,
              onDone: () => done++,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('第 2 单元 k002 题前播一次动画，随后显示题干', (tester) async {
    final items = parseUnit01Items(_src());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(items: items, spec: unitSpecFor(2)),
        ),
      ),
    );
    expect(find.byKey(const Key('unit-concept-animation')), findsOneWidget);
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    await tester.tap(find.byKey(const Key('unit-concept-skip')));
    await tester.pump();
    expect(find.byKey(const Key('prompt')), findsOneWidget);
    expect(find.text('题一'), findsOneWidget);
  });
}
