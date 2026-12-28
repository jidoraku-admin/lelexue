// MA-200：360×640 整课走查问题——按钮固定在屏内、末屏按钮不截断、「动一动」可见、步骤滚进可见区。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _size(WidgetTester t, Size s) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

const _sizes = [Size(360, 640), Size(390, 844)];

void main() {
  for (final size in _sizes) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('$tag 运算顺序三张牌：执行与下一题都固定在屏内，点得动', (t) async {
      await _size(t, size);
      final item = parseExprItems(
        File('assets/pep/g3a/data/math-g3-unit02-expr-items.json')
            .readAsStringSync(),
      ).firstWhere((i) => i.id.endsWith('.e030'));
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExprPracticePage(items: [item, item], groupSize: 2),
          ),
        ),
      );
      for (final k in item.order) {
        await t.tap(find.byKey(Key('expr-card-$k')));
        await t.pump();
      }
      final run = t.getRect(find.byKey(const Key('expr-run')));
      expect(run.bottom, lessThanOrEqualTo(size.height));
      expect(
        t.getRect(find.byKey(const Key('expr-reset'))).bottom,
        lessThanOrEqualTo(size.height),
      );
      await t.tap(find.byKey(const Key('expr-run')));
      await t.pump();
      final next = t.getRect(find.byKey(const Key('expr-next')));
      expect(next.bottom, lessThanOrEqualTo(size.height), reason: '$next');
      expect(next.width, greaterThan(200));
      await t.tap(find.byKey(const Key('expr-next')));
      await t.pump();
      expect(find.textContaining('第 2 / 2 题'), findsOneWidget);
      expect(
        t.getRect(find.byKey(const Key('expr-run'))).bottom,
        lessThanOrEqualTo(size.height),
      );
    });

    testWidgets('$tag 展开图折纸盒：折起来/折不成盒并排在屏内，展开图完整可见', (t) async {
      await _size(t, size);
      final item = parseNetItems(
        File('assets/pep/g3a/data/math-g3-unit01-net-items.json')
            .readAsStringSync(),
      ).firstWhere((i) => i.foldable);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NetPracticePage(items: [item], groupSize: 1)),
        ),
      );
      await t.pump();
      final fold = t.getRect(find.byKey(const Key('net-fold')));
      final cannot = t.getRect(find.byKey(const Key('net-cannot')));
      expect(fold.bottom, lessThanOrEqualTo(size.height));
      expect(cannot.bottom, lessThanOrEqualTo(size.height));
      expect((fold.top - cannot.top).abs(), lessThan(1), reason: '两个按钮同一行');
      expect(fold.width, greaterThan(120));
      // 展开图（第一个可点的面片）不被底部按钮压住。
      final board = t.getRect(find.byKey(const Key('net-prompt')));
      expect(board.bottom, lessThan(fold.top));
    });
  }

  testWidgets('360×640 学页末屏：「学会啦，收进知识卡册」占满一行、上一屏在其下，都在屏内', (t) async {
    await _size(t, const Size(360, 640));
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: LearnLesson('x', const [
            LearnScreen(type: 'scene', text: '情境'),
            LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['a']),
          ]),
          onLearned: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    final next = t.getRect(find.byKey(const Key('learn-next')));
    final prev = t.getRect(find.byKey(const Key('learn-prev')));
    expect(next.width, greaterThanOrEqualTo(296), reason: '主按钮占满一行，文字不会被省略');
    expect(prev.top, greaterThanOrEqualTo(next.bottom));
    expect(prev.bottom, lessThanOrEqualTo(640));
    expect(find.byType(Scrollbar), findsWidgets, reason: '矮屏上常显滚动条提示还有内容');
  });

  testWidgets('360×640 学页「动一动」：按钮在演示上方，点几次后最新一步滚进可见区', (t) async {
    await _size(t, const Size(360, 640));
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: LearnLesson('x', const [
            LearnScreen(
              type: 'demo',
              text:
                  '点「动一动」，一步一步看。'
                  '这一屏文字稍长一些，让内容区需要滚动。',
              demoKind: 'steps',
              demoSteps: ['第一步说明', '第二步说明', '第三步说明', '第四步说明'],
            ),
            LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['a']),
          ]),
          onLearned: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    final act = find.byKey(const Key('learn-demo-act'));
    final demo = find.byKey(const Key('steps-demo'));
    expect(
      t.getRect(act).top,
      lessThan(t.getRect(demo).top),
      reason: '动一动在演示上方',
    );
    expect(t.getRect(act).bottom, lessThanOrEqualTo(560), reason: '不被底栏盖住');
    for (var i = 0; i < 4; i++) {
      await t.tap(act);
      await t.pumpAndSettle();
    }
    final last = t.getRect(find.byKey(const Key('steps-demo-step-3')));
    final bar = t.getRect(find.byKey(const Key('learn-next')));
    expect(last.bottom, lessThanOrEqualTo(bar.top), reason: '最新一步没被底栏盖住');
  });
}
