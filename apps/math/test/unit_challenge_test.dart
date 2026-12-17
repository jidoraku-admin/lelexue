import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/build/build_judge.dart';
import 'package:lelexue_math/units/unit_challenge.dart';

// MA-46-e：单元挑战关样板。
void main() {
  List<BuildItem> items(int n) => [
    for (var i = 0; i < n; i++)
      BuildItem(
        id: 'math.g3.v1.u01.b$i',
        knowledgePointId: 'math.g3.v1.u01.k001',
        variant: 'B1',
        prompt: '题$i',
        top: const ['000', '000', '100'],
        front: const [1, 0, 0],
      ),
  ];

  test('集齐知识卡才开放', () {
    expect(unitCardsComplete(<String>{}, ['a', 'b']), false);
    expect(unitCardsComplete(<String>{'a'}, ['a', 'b']), false);
    expect(unitCardsComplete(<String>{'a', 'b'}, ['a', 'b']), true);
    expect(unitCardsComplete(<String>{'a'}, const <String>[]), false);
  });

  test('三档各取 4 题，越界安全', () {
    final all = items(12);
    expect(tierItems(all, 0).length, 4);
    expect(tierItems(all, 2).first.id, all[8].id);
    expect(tierItems(items(6), 1).length, 2);
    expect(tierItems(items(3), 2), isEmpty);
  });

  testWidgets('先选档再进入搭建，无倒计时', (t) async {
    await t.pumpWidget(MaterialApp(home: UnitChallengePage(items: items(12))));
    expect(find.text('轻松档'), findsOneWidget);
    await t.tap(find.byKey(const Key('challenge-tier-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('build-progress')), findsOneWidget);
    expect(find.textContaining('倒计时'), findsNothing);
  });
}
