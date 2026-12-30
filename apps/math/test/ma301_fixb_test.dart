// MA-301 fixB：复查问题修补——小检查 ✓/✗ 标记、朗读失败提示不盖导航、矮屏要点屏不放配图、
// 刻度尺读数不溢出、结算页「回到课」只回课页。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/layout/math_layout.dart';
import 'package:lelexue_math/build/ruler_judge.dart';
import 'package:lelexue_math/build/ruler_page.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/learn/learn_speaker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/audio/audio_failure.dart';

class _Speaker implements LearnSpeaker {
  @override
  bool get supported => true;
  @override
  void speak(String text) =>
      AudioFailureReporter.report('朗读本屏', 'synthesis-failed');
  @override
  void stop() {}
}

const _lesson = LearnLesson('math.g3.v1.u01.l01', [
  LearnScreen(type: 'scene', text: '情境屏文字'),
  LearnScreen(
    type: 'check',
    text: '小检查',
    check: LearnCheck(
      stem: '从上面看正方体是什么？',
      options: ['正方形', '圆形', '三角形'],
      answer: 0,
      replayScreen: 0,
    ),
  ),
  LearnScreen(
    type: 'keypoints',
    text: '本课要点',
    keyPoints: ['要点甲', '要点乙', '要点丙', '要点丁', '要点戊', '要点己'],
    visual: 'cube',
  ),
]);

final _messengerKey = AudioFailureReporter.messengerKey;

Widget _app() => MaterialApp(
  scaffoldMessengerKey: _messengerKey,
  home: LearnPage(
    title: '学',
    lesson: _lesson,
    onLearned: () {},
    speaker: _Speaker(),
  ),
);

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  setUp(AudioFailureReporter.resetForTest);

  testWidgets('小检查：答错项带 ✗ 描红，正确项带 ✓ 标绿；答对带 ✓', (t) async {
    _size(t, 360, 640);
    await t.pumpWidget(_app());
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    // 未点：不带标记。
    expect(find.text('✗ 圆形'), findsNothing);
    await t.tap(find.byKey(const Key('learn-option-1')));
    await t.pumpAndSettle();
    expect(find.text('✗ 圆形'), findsOneWidget);
    expect(find.text('✓ 正方形'), findsOneWidget);
    expect(find.byKey(const Key('learn-option-wrong-1')), findsOneWidget);
    expect(find.text('三角形'), findsOneWidget);
    // 改选正确项：✓，不再有 ✗。
    await t.tap(find.byKey(const Key('learn-option-0')));
    await t.pumpAndSettle();
    expect(find.text('✓ 正方形'), findsOneWidget);
    expect(find.textContaining('✗'), findsNothing);
    expect(find.byKey(const Key('learn-check-ok')), findsOneWidget);
  });

  testWidgets('朗读失败：提示写在内容里，全局提示条被收起，上一屏/下一屏不被盖', (t) async {
    _size(t, 360, 640);
    await t.pumpWidget(_app());
    await t.tap(find.byKey(const Key('learn-speaker')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('learn-speaker-failed')), findsOneWidget);
    expect(find.text(AudioFailureReporter.hint), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(AudioFailureReporter.failures, isNotEmpty);
    final next = t.getRect(find.byKey(const Key('learn-next')));
    expect(next.bottom, lessThanOrEqualTo(640));
  });

  testWidgets('矮屏 360×640：要点超过 4 条时不放配图，最后一条在底栏上方', (t) async {
    _size(t, 360, 640);
    await t.pumpWidget(_app());
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-option-0')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    final last = t.getRect(find.text('• 要点己'));
    final next = t.getRect(find.byKey(const Key('learn-next')));
    expect(last.bottom, lessThanOrEqualTo(next.top));
  });

  testWidgets('刻度尺 360×640：厘米小数读数一行放不下时收缩，不溢出', (t) async {
    _size(t, 360, 640);
    final items = parseRulerItems(
      File('assets/pep/g3a/data/math-g3-unit03-ruler-items.json')
          .readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RulerPracticePage(items: items, groupSize: 1)),
      ),
    );
    t.widget<Slider>(find.byKey(const Key('ruler-slider'))).onChanged!(93);
    await t.pump();
    final cm = find.byKey(const Key('ruler-unit-cm'));
    if (cm.evaluate().isNotEmpty) {
      await t.tap(cm);
      await t.pump();
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('结算页「回到课」只退出本页回课页，不再开「学」页叠在上面', (t) async {
    var learn = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                key: const Key('go'),
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ExprPracticePage(
                      items: const [],
                      onBackToLearn: () => learn++,
                    ),
                  ),
                ),
                child: const Text('课页'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    await t.tap(find.text('回到课'));
    await t.pumpAndSettle();
    expect(learn, 0);
    expect(find.byKey(const Key('go')), findsOneWidget);
  });

  testWidgets('运算顺序 360×640：摆错出反馈后题干仍固定在屏内', (t) async {
    _size(t, 360, 640);
    final items = parseExprItems(
      File('assets/pep/g3a/data/math-g3-unit02-expr-items.json')
          .readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ExprPracticePage(items: items, groupSize: 1)),
      ),
    );
    final item = items.first;
    // 按反序放牌再执行（两步题），或只放一部分再执行，都会出反馈。
    final wrongOrder = item.order.reversed.toList();
    for (final k in wrongOrder) {
      await t.tap(find.byKey(Key('expr-card-$k')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('expr-run')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('expr-feedback')), findsOneWidget);
    final prompt = t.getRect(find.byKey(const Key('expr-prompt')));
    expect(prompt.top, greaterThanOrEqualTo(0));
    expect(prompt.bottom, lessThan(640));
  });

  testWidgets('MathPinnedActions：内容变短、滚动位置回弹时重建滚动区（读屏语义不留旧位置）', (t) async {
    _size(t, 360, 640);
    final ctl = ScrollController();
    var tall = true;
    late StateSetter set;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (c, ss) {
              set = ss;
              return MathPinnedActions(
                controller: ctl,
                content: SizedBox(height: tall ? 1500 : 80),
                actions: const SizedBox(height: 40),
              );
            },
          ),
        ),
      ),
    );
    ctl.jumpTo(ctl.position.maxScrollExtent);
    await t.pump();
    expect(ctl.offset, greaterThan(500));
    set(() => tall = false);
    await t.pumpAndSettle();
    expect(ctl.offset, 0);
    expect(t.takeException(), isNull);
  });
}
