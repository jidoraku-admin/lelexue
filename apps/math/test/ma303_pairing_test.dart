// MA-303：搭配树（比赛场次）——①连线点击区≥44，连续快点（间隔 100/200ms 与不等待）每场都接上；
// ②答错后说明行和题干一起固定在上面，360×640 不再被滚到题干下面只露半截。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:material_ui/material_ui.dart';

String _rr(int n) => jsonEncode({
  'items': [
    {
      'id': 'r$n',
      'itemType': 'math.build',
      'variant': 'pairing',
      'knowledgePoint': 'math.g3.v1.u07.k012',
      'prompt': '$n 支队比赛，每两队赛一场。',
      'mode': 'roundRobin',
      'groupA': [for (var i = 1; i <= n; i++) '$i队'],
    },
  ],
});

Future<void> _pump(WidgetTester t, int n, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: PairingPracticePage(items: parsePairingItems(_rr(n)), groupSize: 1),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final size in const [Size(360, 640), Size(1280, 800)]) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';
    testWidgets('每个队的点击区至少 44×44（$tag）', (t) async {
      await _pump(t, 6, size);
      for (var i = 0; i < 6; i++) {
        final r = t.getRect(find.byKey(Key('pairing-team-$i')));
        expect(r.width, greaterThanOrEqualTo(44), reason: 'team $i');
        expect(r.height, greaterThanOrEqualTo(44), reason: 'team $i');
      }
    });

    for (final gap in const [0, 100, 200]) {
      testWidgets('连续快点（间隔 ${gap}ms）：4 队 6 场按顺序全部接上（$tag）', (t) async {
        await _pump(t, 4, size);
        for (var a = 0; a < 4; a++) {
          for (var b = a + 1; b < 4; b++) {
            await t.tap(find.byKey(Key('pairing-team-$a')));
            if (gap > 0) await t.pump(Duration(milliseconds: gap));
            await t.tap(find.byKey(Key('pairing-team-$b')));
            if (gap > 0) await t.pump(Duration(milliseconds: gap));
          }
        }
        await t.pump();
        expect(find.text('已连出 6 场'), findsOneWidget);
      });
    }

    testWidgets('答错后：说明行和题干都在屏内，反馈也能看到（$tag）', (t) async {
      await _pump(t, 5, size);
      await t.tap(find.byKey(const Key('pairing-team-0')));
      await t.tap(find.byKey(const Key('pairing-team-1')));
      await t.pump();
      await t.tap(find.byKey(const Key('pairing-check')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pairing-feedback')), findsOneWidget);
      for (final k in ['pairing-prompt', 'pairing-guide', 'pairing-count']) {
        final r = t.getRect(find.byKey(Key(k)));
        expect(r.top, greaterThanOrEqualTo(0), reason: k);
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
      }
      // 说明行在题干下面、不与题干重叠。
      final prompt = t.getRect(find.byKey(const Key('pairing-prompt')));
      final guide = t.getRect(find.byKey(const Key('pairing-guide')));
      expect(guide.top, greaterThanOrEqualTo(prompt.bottom - 0.5));
    });
  }
}
