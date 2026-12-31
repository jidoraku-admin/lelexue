import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/streak.dart';
import 'package:lelexue_chinese/ui/radical_pick_page.dart';
import 'package:material_ui/material_ui.dart';

import 'radical_pick_page_test.dart' show loadData;

void main() {
  test('重做答错的题不算连对；没过关（一次答对 0）不出现「学会了」小结', () {
    final s = Streak();
    // 10 题全答错一次，再依次重做答对：连对仍为 0。
    for (var i = 0; i < 10; i++) {
      s.miss();
    }
    for (var i = 0; i < 10; i++) {
      s.hit(retry: true);
    }
    expect(s.best, 0);
    expect(s.summary(10, firstTry: 0), '');
    // 过关时照常说，连对只数一次就答对的。
    final t = Streak()
      ..hit()
      ..hit()
      ..miss()
      ..hit(retry: true)
      ..hit();
    expect(t.summary(5, firstTry: 4), '这组你学会了 5 道题，最长连对 2 题');
  });

  test('组末小结：记最长连对，重置清零', () {
    final s = Streak();
    expect(s.summary(5), '这组你学会了 5 道题');
    s
      ..hit()
      ..hit()
      ..hit()
      ..miss()
      ..hit();
    expect(s.best, 3);
    expect(s.summary(5), '这组你学会了 5 道题，最长连对 3 题');
    s.reset();
    expect(s.best, 0);
  });

  test('连对 2 题起追加文字，答错清零，重置清零', () {
    final s = Streak();
    s.hit();
    expect(s.decorate('对了！'), '对了！');
    s.hit();
    expect(s.decorate('对了！'), '对了！ 已连对 2 题');
    s.miss();
    expect(s.count, 0);
    expect(s.decorate('对了！'), '对了！');
    s
      ..hit()
      ..hit()
      ..reset();
    expect(s.count, 0);
  });

  testWidgets('偏旁选字：连对两题出现「已连对 2 题」，答错后消失', (tester) async {
    final config = buildRadicalPickConfig(
      loadData(),
      (_) {},
      random: Random(3),
    );
    await tester.pumpWidget(MaterialApp(home: RadicalPickPage(config: config)));

    Future<void> answer(int i, {required bool right}) async {
      final q = config.questions[i];
      final o = right
          ? q.answer
          : q.options.firstWhere((o) => o.id != q.answer.id);
      await tester.tap(find.byKey(ValueKey('option-${o.id}')));
      await tester.pump();
    }

    await answer(0, right: true);
    expect(find.text('对了！'), findsOneWidget);
    await answer(1, right: true);
    expect(find.text('对了！ 已连对 2 题'), findsOneWidget);
    await answer(2, right: false);
    expect(find.textContaining('已连对'), findsNothing);
  });
}
