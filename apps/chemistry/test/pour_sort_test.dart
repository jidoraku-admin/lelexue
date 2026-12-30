import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

// 页面与判定测试用固定的一关数据（不随题库增删变动）；真实题库另由下面「数据」用例覆盖。
const _fixture =
    r'''{"levels": [{"id": "ps-u03-1", "knowledgePointId": "chemistry.g9.v1.u03.k001", "level": 1, "title": "倒水分类：混合物、单质、化合物（第一关）", "explain": "混合物由多种物质混在一起；单质只含一种元素；化合物含两种或两种以上元素。", "bottles": [{"id": "mix", "name": "混合物"}, {"id": "ele", "name": "单质"}, {"id": "com", "name": "化合物"}], "items": [{"id": "air", "label": "空气", "bottle": "mix", "why": "空气由氮气、氧气等多种物质混合而成。"}, {"id": "sea", "label": "海水", "bottle": "mix", "why": "海水里有水、盐等多种物质。"}, {"id": "o2", "label": "氧气", "bottle": "ele", "why": "氧气只由氧元素一种元素组成。"}, {"id": "fe", "label": "铁", "bottle": "ele", "why": "铁只由铁元素一种元素组成。"}, {"id": "h2o", "label": "水", "bottle": "com", "why": "水由氢、氧两种元素组成，是化合物。"}, {"id": "co2", "label": "二氧化碳", "bottle": "com", "why": "二氧化碳由碳、氧两种元素组成。"}]}]}''';

List<PourLevel> _levels() => parsePourLevels(_fixture);

List<PourLevel> _bankLevels() => parsePourLevels(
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
  test('数据：每关 2～4 个瓶、每瓶都有物品', () {
    final lv = _bankLevels();
    expect(lv.length, greaterThanOrEqualTo(2));
    for (final l in lv) {
      expect(l.bottles.length, inInclusiveRange(2, 4));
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
    expect(find.text('完成，回到课'), findsOneWidget);
    expect(find.textContaining('一次答对 ${l.items.length - 1} /'), findsOneWidget);
    // 决定 0094 补充：结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pour_sort_settlement.png'),
    );
  });
}
