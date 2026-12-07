import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

const _k001 = Unit01Item(
  id: 'math.g3.v1.u01.k001',
  game: 'match_viewpoint',
  prompt: '从上面看是什么？',
  answer: '正方形',
  distractors: ['圆', '三角形'],
);
const _k002 = Unit01Item(
  id: 'math.g3.v1.u01.k002',
  game: 'observe_choice',
  prompt: '从左边看，看到几个方块？',
  answer: '2',
  distractors: ['1', '3'],
);

Widget _app(List<Unit01Item> items) =>
    MaterialApp(home: Scaffold(body: Unit01Page(items: items)));

void main() {
  testWidgets('match_viewpoint 先播视点换位，再播俯视，之后显示题干', (tester) async {
    await tester.pumpWidget(_app(const [_k001]));
    expect(find.byKey(const Key('concept-animation')), findsOneWidget);
    expect(find.byKey(const Key('prompt')), findsNothing);
    expect(find.text('同一个物体'), findsOneWidget);
    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    expect(find.text('站到正上面看'), findsOneWidget);
    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('跳过按钮立即进入下一段或题干', (tester) async {
    await tester.pumpWidget(_app(const [_k001]));
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('observe_choice 不播概念动画', (tester) async {
    await tester.pumpWidget(_app(const [_k002]));
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('字幕随镜头切换；每种动画只播一次', (tester) async {
    await tester.pumpWidget(_app(const [_k001, _k001]));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('从左边看'), findsOneWidget);
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('option-正方形')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('减少动态效果时仍显示字幕且可播完', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(body: Unit01Page(items: const [_k001])),
        ),
      ),
    );
    expect(find.text('同一个物体'), findsOneWidget);
    await tester.pump(const Duration(seconds: 13));
    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });
}
