import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';

// MA-46-b：连击与「本次学会了」小结。
Unit01Item _item(String id) => Unit01Item(
  id: id,
  game: 'match_viewpoint',
  prompt: '题 $id',
  answer: '对',
  distractors: const ['错'],
);

void main() {
  testWidgets('连续答对 2 题显示连击，答错归零；小结给出本次学会了', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: [
              _item('math.g3.v1.u01.k001'),
              _item('math.g3.v1.u01.k002'),
              _item('math.g3.v1.u01.k003'),
            ],
            showConcepts: false,
          ),
        ),
      ),
    );
    Future<void> answer(String o) async {
      await tester.tap(find.byKey(Key('option-$o')));
      await tester.pump();
    }

    Future<void> next() async {
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }

    await answer('对');
    expect(find.byKey(const Key('streak')), findsNothing);
    await next();
    await answer('对');
    expect(find.text('连击 2'), findsOneWidget);
    await next();
    await answer('错');
    expect(find.byKey(const Key('streak')), findsNothing);
    await answer('对');
    await next();
    expect(find.text('本次学会了 3 个知识点'), findsOneWidget);
  });

  // MA-46-b：随时可停不丢进度。
  testWidgets('先到这里直接小结，已答的题保留', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: [
              _item('math.g3.v1.u01.k001'),
              _item('math.g3.v1.u01.k002'),
              _item('math.g3.v1.u01.k003'),
            ],
            showConcepts: false,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('option-对')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('practice-pause')));
    await tester.pump();
    expect(find.text('本轮答对 1 / 1 题'), findsOneWidget);
    expect(find.text('本次学会了 1 个知识点'), findsOneWidget);
  });

  // MA-106 C6：一题没答点「先到这里」不出 0 题结算，回到上一页。
  testWidgets('一题没答点先到这里：不出 0 题结算，直接返回', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  body: Unit01Page(
                    items: [_item('math.g3.v1.u01.k001')],
                    showConcepts: false,
                  ),
                ),
              ),
            ),
            child: const Text('进入'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('进入'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('practice-pause')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('summary')), findsNothing);
    expect(find.text('进入'), findsOneWidget);
  });

  // MA-46-b：答对自动进下一题。
  testWidgets('答对自动进下一题，答错不自动跳', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: [_item('math.g3.v1.u01.k001'), _item('math.g3.v1.u01.k002')],
            showConcepts: false,
            autoAdvanceDelay: const Duration(milliseconds: 500),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('option-对')));
    await tester.pump();
    expect(find.text('题 math.g3.v1.u01.k001'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('题 math.g3.v1.u01.k002'), findsOneWidget);
    await tester.tap(find.byKey(const Key('option-错')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('题 math.g3.v1.u01.k002'),
      findsOneWidget,
      reason: '答错不自动跳',
    );
    await tester.tap(find.byKey(const Key('option-对')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('summary')), findsOneWidget);
    expect(find.text('本次学会了 2 个知识点'), findsOneWidget);
  });

  // MA-46-b：连续答错 2 题提示先看一遍学习。
  testWidgets('连续答错 2 题提示先看一遍学习，答对后归零', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: [
              _item('math.g3.v1.u01.k001'),
              _item('math.g3.v1.u01.k002'),
              _item('math.g3.v1.u01.k003'),
              _item('math.g3.v1.u01.k004'),
            ],
            showConcepts: false,
            learnLesson: const LearnLesson('l', [
              LearnScreen(type: 'scene', text: 'x'),
            ]),
            onBackToLearn: (_) {},
          ),
        ),
      ),
    );
    Future<void> tap(String label) async {
      await tester.tap(find.byKey(Key('option-$label')));
      await tester.pump();
    }

    Future<void> next() async {
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }

    await tap('错');
    expect(find.byKey(const Key('wrong-run-hint')), findsNothing);
    await tap('对');
    await next();
    await tap('错');
    expect(find.byKey(const Key('wrong-run-hint')), findsOneWidget);
    await tap('对');
    await next();
    await tap('对');
    await next();
    await tap('错');
    expect(find.byKey(const Key('wrong-run-hint')), findsNothing);
  });
}
