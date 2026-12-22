import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/units/final_map.dart';

String _asset() =>
    File('assets/pep/g3a/data/math-g3-unit07-map.json').readAsStringSync();

MasteryTracker _t(Map<String, List<bool>> r) {
  final t = MasteryTracker();
  r.forEach((k, v) {
    for (final x in v) {
      t.record(k, x);
    }
  });
  return t;
}

void main() {
  final spec = parseFinalMapSpec(_asset());

  test('资产可解析，候选数量足够', () {
    expect(spec.candidates.length, greaterThanOrEqualTo(spec.stageCount));
  });

  test('全部掌握 / 全部薄弱 / 混合：输出稳定且长度为 stageCount', () {
    final good = _t({
      for (final c in spec.candidates) c.knowledgePointId: [true, true],
    });
    final bad = _t({
      for (final c in spec.candidates) c.knowledgePointId: [false, false],
    });
    final mixed = _t({
      spec.candidates[3].knowledgePointId: [false, false],
      spec.candidates[1].knowledgePointId: [true, true],
    });
    for (final t in [good, bad, mixed]) {
      final a = pickStages(t, spec.candidates, count: spec.stageCount);
      final b = pickStages(t, spec.candidates, count: spec.stageCount);
      expect(a.map((s) => s.id), b.map((s) => s.id));
      expect(a.length, spec.stageCount);
    }
    final m = pickStages(mixed, spec.candidates, count: 4);
    expect(m.first.id, spec.candidates[3].id);
    expect(m.map((s) => s.id), isNot(contains(spec.candidates[1].id)));
    final g = pickStages(good, spec.candidates, count: 4);
    expect(g.map((s) => s.id), spec.candidates.take(4).map((c) => c.id));
  });

  test('引用不存在的玩法 / 非法数据抛 FormatException', () {
    expect(
      () => parseFinalMapSpec(
        '{"stageCount":3,"candidates":['
        '{"id":"a","play":"nope","knowledgePoint":"math.g3.v1.u01.k005","itemFrom":0,"itemTo":3},'
        '{"id":"b","play":"net","knowledgePoint":"math.g3.v1.u01.k006","itemFrom":0,"itemTo":3},'
        '{"id":"c","play":"expr","knowledgePoint":"math.g3.v1.u02.k001","itemFrom":0,"itemTo":3}]}',
      ),
      throwsFormatException,
    );
    expect(() => parseFinalMapSpec('[]'), throwsFormatException);
    expect(() => parseFinalMapSpec('{'), throwsFormatException);
  });

  testWidgets('一次通过全部小关，结业事件只发一次；没过不发', (tester) async {
    final stages = pickStages(MasteryTracker(), spec.candidates, count: 3);
    var fired = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: FinalMapPage(
          stages: stages,
          onVolumeDone: () => fired++,
          stageBuilder: (ctx, stage, onDone) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  key: const Key('pass'),
                  onPressed: () => onDone(true),
                  child: const Text('过'),
                ),
                TextButton(
                  key: const Key('fail'),
                  onPressed: () => onDone(false),
                  child: const Text('没过'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('去闯关'), findsNWidgets(3));
    await tester.tap(find.text('去闯关').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fail')));
    await tester.pumpAndSettle();
    expect(fired, 0);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('去闯关').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pass')));
      await tester.pumpAndSettle();
    }
    expect(fired, 1);
    expect(find.byKey(const Key('map-volume-done')), findsOneWidget);
    await tester.tap(find.text('再玩一次').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pass')));
    await tester.pumpAndSettle();
    expect(fired, 1);
  });
}
