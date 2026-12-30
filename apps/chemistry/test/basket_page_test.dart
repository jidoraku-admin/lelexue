import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/basket_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/basket/basket_page.dart';
import 'package:lelexue_chemistry/slices/lab_art/lab_art.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

BasketQuestion _q() => parseBasketQuestions(
  File('assets/rj/g9a/data/chemistry_basket.json').readAsStringSync(),
).first;

// 只换数据：另一课（元素、单质、化合物）的 fixture，同一份代码跑通。
const _u03Fixture = '''
{"questions": [{
  "id": "fx-u03", "knowledgePointId": "chemistry.g9.v1.u03.k001",
  "title": "分类篮：单质与化合物", "groupSize": 5,
  "retryHint": "再想想：这种物质由几种元素组成？", "explain": "单质只含一种元素。",
  "baskets": [
    {"id": "simple", "label": "单质", "hint": "只含一种元素"},
    {"id": "compound", "label": "化合物", "hint": "含两种以上元素"}],
  "items": [
    {"id": "a", "label": "氧气", "basketId": "simple", "reason": "只含氧元素。"},
    {"id": "b", "label": "水", "basketId": "compound", "reason": "含氢、氧两种元素。"},
    {"id": "c", "label": "铁", "basketId": "simple", "reason": "只含铁元素。"},
    {"id": "d", "label": "二氧化碳", "basketId": "compound", "reason": "含碳、氧。"},
    {"id": "e", "label": "氮气", "basketId": "simple", "reason": "只含氮元素。"}]}]}
''';

Widget _app(ChemistryScoring s, BasketQuestion q) => MaterialApp(
  home: BasketPage(scoring: s, question: q),
);

Future<void> _put(WidgetTester t, String item, String basket) async {
  await t.ensureVisible(find.byKey(Key('basket-card-$item')));
  await t.tap(find.byKey(Key('basket-card-$item')));
  await t.pump();
  await t.ensureVisible(find.byKey(Key('basket-$basket')));
  await t.tap(find.byKey(Key('basket-$basket')));
  await t.pump();
}

void main() {
  testWidgets('仪器归位：每件仪器卡带外形示意图，拖的是图；放对后篮内仍带小图', (tester) async {
    final q = parseBasketQuestions(
      File('assets/rj/g9a/data/chemistry_basket.json').readAsStringSync(),
    ).firstWhere((x) => x.id == 'basket-u01-instrument');
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    expect(find.byType(InstrumentArt), findsNWidgets(6));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/basket_instrument_art.png'),
    );
    final tube = q.items.firstWhere((i) => i.label == '试管');
    await _put(tester, tube.id, tube.basketId);
    expect(find.byKey(Key('basket-in-${tube.id}')), findsOneWidget);
    expect(find.byType(InstrumentArt), findsNWidgets(6));
  });

  testWidgets('能进入；无计时、排名、下落；保留不在家操作', (tester) async {
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), _q()));
    expect(find.text('仅作教材实验示意，不在家操作'), findsOneWidget);
    for (final w in ['倒计时', '排名', '快点', '剩余时间', '下落']) {
      expect(find.textContaining(w), findsNothing);
    }
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('放走一张卡后篮子位置不变（C-IN-81 ⑩）', (tester) async {
    final q = _q();
    await tester.binding.setSurfaceSize(const Size(800, 1600)); // 不滚动，位置才可比
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    final ice = q.items.firstWhere((i) => i.label.contains('冰块'));
    final before = tester.getTopLeft(find.byKey(const Key('basket-physical')));
    await _put(tester, ice.id, 'physical');
    expect(find.byKey(Key('basket-in-${ice.id}')), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('basket-physical'))), before);
  });

  testWidgets('放走一张卡后其余卡片位置不变（固定槽位）', (tester) async {
    final q = _q();
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    final group = q.items.take(q.groupSize).toList();
    final first = group.first;
    final others = group.skip(1).toList();
    final before = {
      for (final i in others)
        i.id: tester.getTopLeft(find.byKey(Key('basket-card-${i.id}'))),
    };
    await _put(tester, first.id, first.basketId);
    for (final i in others) {
      expect(
        tester.getTopLeft(find.byKey(Key('basket-card-${i.id}'))),
        before[i.id],
        reason: '${i.label} 不应因别的卡放走而挪位',
      );
    }
  });

  testWidgets('放错时卡片和篮子都出红框，与文字提示同色；放对后红框消失', (tester) async {
    final q = _q();
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    final ice = q.items.firstWhere((i) => i.label.contains('冰块'));
    const red = Color(0xFFC62828);
    await _put(tester, ice.id, 'chemical');
    final basket = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(const Key('basket-chemical')),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      ((basket.decoration! as BoxDecoration).border! as Border).top.color,
      red,
    );
    final card = tester.widget<Material>(
      find
          .ancestor(
            of: find.byKey(Key('basket-card-${ice.id}')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect((card.shape! as RoundedRectangleBorder).side.color, red);
    final hint = tester.widget<Text>(find.byKey(const Key('basket-hint')));
    expect(hint.style!.color, red);
    await _put(tester, ice.id, 'physical');
    expect(find.byKey(Key('basket-in-${ice.id}')), findsOneWidget);
  });

  testWidgets('放错只提示判据、不泄露答案、卡仍可再放；放对显示依据', (tester) async {
    final q = _q();
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    final ice = q.items.firstWhere((i) => i.label.contains('冰块'));
    await _put(tester, ice.id, 'chemical');
    expect(find.byKey(const Key('basket-hint')), findsOneWidget);
    expect(find.textContaining(ice.reason), findsNothing);
    // 提示点名这件东西和放错的篮子，不只是通用一句。
    expect(find.textContaining('「${ice.label}」不属于「'), findsOneWidget);
    expect(find.byKey(Key('basket-card-${ice.id}')), findsOneWidget);
    await _put(tester, ice.id, 'physical');
    expect(find.byKey(Key('basket-in-${ice.id}')), findsOneWidget);
    expect(find.textContaining(ice.reason), findsOneWidget);
  });

  testWidgets('一组做完走到结算页（乐乐、星级、下一步）；放错不扣分（首次作答计一次）', (tester) async {
    final q = _q();
    final s = ChemistryScoring(userId: UserId('u'));
    await tester.pumpWidget(_app(s, q));
    for (final i in q.items) {
      await _put(tester, i.id, i.basketId);
    }
    // 走到结算页：乐乐、星级、下一步，学到了什么可点开看讲解。
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('完成，回到课'), findsOneWidget);
    expect(
      find.textContaining('一次答对 ${q.items.take(q.groupSize).length} /'),
      findsOneWidget,
    );
    // 决定 0094：结算页 golden 图（分类篮判断篮两处同页）。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/basket_settlement.png'),
    );
  });

  testWidgets('只换数据：u03 fixture 喂同一页面跑通', (tester) async {
    final q = parseBasketQuestions(_u03Fixture).first;
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    for (final i in q.items) {
      await _put(tester, i.id, i.basketId);
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('safety 非空时先显示安全提示', (tester) async {
    final q = parseBasketQuestions(
      _u03Fixture.replaceFirst(
        '"groupSize": 5,',
        '"groupSize": 5, "safety": "只看图示，不动手操作",',
      ),
    ).first;
    await tester.pumpWidget(_app(ChemistryScoring(userId: UserId('u')), q));
    expect(find.textContaining('安全提示：只看图示'), findsOneWidget);
    expect(find.byKey(const Key('basket-card-a')), findsNothing);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.byKey(const Key('basket-card-a')), findsOneWidget);
  });
  test('2★ 应用：物理性质与化学性质一组，两个篮子都有物品（C-IN-81 ⑦）', () {
    final qs = parseBasketQuestions(
      File('assets/rj/g9a/data/chemistry_basket.json').readAsStringSync(),
    );
    final q = qs.firstWhere((e) => e.id == 'basket-u01-property');
    expect(q.items.length, q.groupSize);
    for (final b in q.baskets) {
      expect(q.items.where((i) => i.basketId == b.id), isNotEmpty);
    }
  });
}
