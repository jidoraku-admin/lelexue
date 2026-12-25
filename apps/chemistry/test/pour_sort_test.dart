import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

List<PourLevel> _levels() => parsePourLevels(
  File('assets/rj/g9a/data/chemistry_pour_sort.json').readAsStringSync(),
);

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

Widget _app(PourLevel l) => MaterialApp(
  home: PourSortPage(
    scoring: ChemistryScoring(userId: UserId('u')),
    level: l,
  ),
);

void main() {
  test('数据：每关 3 个瓶、每瓶都有物品', () {
    final lv = _levels();
    expect(lv.length, greaterThanOrEqualTo(2));
    for (final l in lv) {
      expect(l.bottles.length, 3);
      for (final b in l.bottles) {
        expect(l.countIn(b.id), greaterThan(0));
      }
    }
  });

  test('判定：倒对给理由，倒错说明真正类别', () {
    final l = _levels().first;
    final air = l.items.firstWhere((i) => i.id == 'air');
    expect(judgePour(l, air, 'mix').ok, isTrue);
    final bad = judgePour(l, air, 'ele');
    expect(bad.ok, isFalse);
    expect(bad.note, contains('混合物'));
  });

  test('数据校验：缺字段报错', () {
    expect(() => parsePourLevels('{"levels": []}'), throwsFormatException);
    expect(() => parsePourLevels('{"x":1}'), throwsFormatException);
  });

  testWidgets('页面：倒错变浑并提示，倒对入瓶，倒完结算', (t) async {
    final l = _levels().first;
    await t.pumpWidget(_app(l));
    expect(find.byKey(const Key('ps-finger')), findsOneWidget);
    await _tap(t, 'ps-item-air');
    await _tap(t, 'ps-bottle-ele');
    expect(find.byKey(const Key('ps-cloudy')), findsOneWidget);
    expect(find.byKey(const Key('ps-note')), findsOneWidget);
    expect(find.byKey(const Key('ps-item-air')), findsOneWidget);
    for (final i in l.items) {
      await _tap(t, 'ps-item-${i.id}');
      await _tap(t, 'ps-bottle-${i.bottleId}');
    }
    // 走到结算页：乐乐、星级、下一步。
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('下一步'), findsOneWidget);
    expect(
      find.textContaining('一次答对 ${l.items.length - 1} /'),
      findsOneWidget,
    );
    // 决定 0094 补充：结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pour_sort_settlement.png'),
    );
  });
}
