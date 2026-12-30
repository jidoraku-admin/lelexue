// MA-300 gamesB：经验飘字字体、搭配树/角卡拼搭固定底栏、找角不用 emoji、消行行有语义。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:lelexue_math/layout/math_layout.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/xp/xp_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxTheme;

const _sizes = [Size(360, 640), Size(1905, 840)];

void _size(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('经验飘字用打包字体且无下划线（否则浏览器去 gstatic 取字体）', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Stack(children: [XpGainEffect(gained: 20, onDone: () {})]),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
    final w = t.widget<Text>(find.text('+20 经验'));
    expect(w.style?.fontFamily, LxTheme.fontFamily);
    expect(w.style?.decoration, TextDecoration.none);
    await t.pump(const Duration(seconds: 3));
  });

  test('找角图标不是 emoji', () {
    for (final e in findAngleIcons.entries) {
      expect(e.key.runes.every((r) => r < 0x1F000), isTrue);
    }
    expect(findAngleIcon('书本的一角'), isA<IconData>());
    expect(findAngleIcon('没登记的'), Icons.square_foot);
  });

  for (final s in _sizes) {
    testWidgets(
      '搭配树 ${s.width.toInt()}×${s.height.toInt()}：检查钮固定在屏内，树不用 emoji',
      (t) async {
        _size(t, s);
        final items = parsePairingItems(
          '{"groupSize":2,"items":['
          '{"id":"g1","itemType":"math.build","variant":"pairing","knowledgePoint":"math.g3.v1.u07.k012","mode":"roundRobin","prompt":"一","groupA":["一队","二队","三队","四队"]}'
          ']}',
        );
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PairingPracticePage(items: items, groupSize: 2),
            ),
          ),
        );
        expect(find.byType(MathPinnedActions), findsOneWidget);
        final r = t.getRect(find.byKey(const Key('pairing-check')));
        expect(r.bottom, lessThanOrEqualTo(s.height));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(find.textContaining('🌳'), findsNothing);
        expect(find.textContaining('🌿'), findsNothing);
      },
    );

    testWidgets('角卡拼搭 ${s.width.toInt()}×${s.height.toInt()}：检查钮固定在屏内', (
      t,
    ) async {
      _size(t, s);
      final items = parseAngleItems(
        File('assets/pep/g3a/data/math-g3-unit05-build-items.json')
            .readAsStringSync(),
      );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnglePracticePage(
              items: [items.first],
              tracker: MasteryTracker(),
            ),
          ),
        ),
      );
      expect(find.byType(MathPinnedActions), findsOneWidget);
      expect(find.byKey(const Key('angle-prompt')), findsOneWidget);
      expect(t.getRect(find.text('检查')).bottom, lessThanOrEqualTo(s.height));
    });
  }

  testWidgets('方块消行：每一行有语义按钮，读屏也能放块', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineClearPage(
            item: const LineClearItem(
              id: 'x',
              prompt: 'p',
              capacities: [5],
              pieces: [3, 2],
              knowledgePointId: 'math.g3.v1.u06.k006',
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('第 1 行，已放 0 格')), findsOneWidget);
    h.dispose();
  });
}
