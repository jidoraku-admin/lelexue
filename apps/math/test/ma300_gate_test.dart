// MA-300（闯关组）：①闯关过没过看结算成绩，全错不算过、不亮灯；②期末的「本册学完啦」不再出现在课内闯关；
// ③只有一关时点「闯」直接开始；④练习题有「第 N / M 题」，答错给正确答案；⑤排序题答错标红。
import 'dart:convert';
import 'dart:io';

import 'back_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'lesson_nav.dart' show tapVisible;
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/units/final_map.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

Map<String, dynamic> _choice(String id) => {
  'id': id,
  'knowledgePoints': ['math.g3.v1.u04.k012'],
  'itemType': 'math.apply_choice',
  'stem': {'text': '300 是几位数？'},
  'options': [
    {'text': '三位数'},
    {'text': '两位数'},
    {'text': '四位数'},
  ],
  'answer': {'kind': 'choice', 'index': 0},
  'params': {'hint': '视视：数一数有几个数字。'},
};

Unit01Page _page({required List<Unit01Item> items}) => Unit01Page(
  items: const [],
  applyItems: items,
  startInApply: true,
  showConcepts: false,
);

void main() {
  final items = parseUnit01Items(
    jsonEncode({
      'items': [_choice('math.g3.v1.u04.a001'), _choice('math.g3.v1.u04.a002')],
    }),
    allowedGames: const {'apply_choice'},
  );

  testWidgets('练习题有「第 N / M 题」，答错给出正确答案', (t) async {
    for (final size in const [Size(360, 640), Size(1905, 840)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: _page(items: items)),
        ),
      );
      await t.pump();
      expect(
        (t.widget(find.byKey(const Key('item-progress'))) as Text).data,
        '第 1 / 2 题',
      );
      await t.tap(find.byKey(const Key('option-两位数')));
      await t.pump();
      expect(
        (t.widget(find.byKey(const Key('correct-answer'))) as Text).data,
        '正确答案：三位数',
      );
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('结算页出现时上报成绩：全错 0/2、全对 2/2', (t) async {
    Future<(int, int)> play(bool right) async {
      int? c, n;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathStepFlow(
              key: UniqueKey(),
              onNext: () {},
              isLast: false,
              onResult: (a, b) {
                c = a;
                n = b;
              },
              child: _page(items: items),
            ),
          ),
        ),
      );
      await t.pump();
      for (var i = 0; i < 2; i++) {
        await t.tap(find.byKey(Key(right ? 'option-三位数' : 'option-两位数')));
        await t.pump();
        if (!right) {
          // 答错：「我知道了」继续；会把错题再追加一次，这里只做首轮。
          await t.tap(find.text('我知道了'));
        } else {
          await t.tap(find.byKey(const Key('math-next-item')));
        }
        await t.pumpAndSettle();
      }
      // 答错的题会再追加一次，用「先到这里」直接看小结。
      if (find.byKey(const Key('practice-pause')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const Key('practice-pause')));
        await t.pumpAndSettle();
      }
      await t.pumpAndSettle();
      return (c ?? -1, n ?? -1);
    }

    expect(await play(false), (0, 2));
    expect(await play(true), (2, 2));
  });

  testWidgets('闯关地图：没过的关写「还没过」，全部通过才出完成语，且不是「本册学完啦」', (t) async {
    final stages = [
      const MapStage(
        id: 'a',
        sourcePage: PlayKind.choice,
        knowledgePointId: 'math.g3.v1.u04.k012',
        itemFrom: 0,
        itemTo: 0,
      ),
    ];
    var result = false;
    await t.pumpWidget(
      MaterialApp(
        home: FinalMapPage(
          stages: stages,
          stageTitle: (_) => '应用挑战',
          doneText: '这一课的闯关都通过啦！',
          stageBuilder: (ctx, s, onDone) => Scaffold(
            body: TextButton(
              key: const Key('finish'),
              onPressed: () => onDone(result),
              child: const Text('结束'),
            ),
          ),
        ),
      ),
    );
    await tapVisible(t, find.text('去闯关'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('finish')));
    await t.pumpAndSettle();
    expect(find.textContaining('还没过，再试一次'), findsOneWidget);
    expect(find.textContaining('（已通过）'), findsNothing);
    expect(find.byKey(const Key('map-volume-done')), findsNothing);

    result = true;
    await tapVisible(t, find.text('去闯关'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('finish')));
    await t.pumpAndSettle();
    expect(find.textContaining('（已通过）'), findsOneWidget);
    expect(find.text('这一课的闯关都通过啦！'), findsOneWidget);
    expect(find.textContaining('本册学完啦'), findsNothing);
  });

  testWidgets('课页「闯」只有一关：直接开始；没过不亮灯，过了才记闯', (t) async {
    final first = lessonsOfUnit(1).first;
    void Function(bool)? finish;
    final settled = <bool>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonListPage(
            unitNo: 1,
            read: (unitNo, kind) async => kind == LessonStepKind.observe
                ? File(unitSpecFor(unitNo)!.dataFile!).readAsStringSync()
                : null,
            awardedKeys: () => const <String>{},
            openStep: (l, k, s, n) {},
            openChallenge: (l, k, s, f) => finish = f,
            onSettled: (l, {required dare}) => settled.add(dare),
            unlockAll: true,
            learned: () => {learnLessonId(first)},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tapVisible(t, find.byKey(const Key('math-lesson-1-1')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('lesson-step-challenge')));
    await tapVisible(t, find.byKey(const Key('lesson-step-challenge')));
    await t.pumpAndSettle();
    expect(finish, isNotNull, reason: '点「闯」直接打开这一关');
    expect(find.textContaining('闯一闯'), findsNothing);
    finish!(false);
    await t.pump();
    expect(settled.where((d) => d), isEmpty, reason: '全错不算过');
    finish!(true);
    await t.pump();
    expect(settled.where((d) => d), isNotEmpty);
  });

  Widget listPage(Set<String> learned) => MaterialApp(
    home: Scaffold(
      body: LessonListPage(
        unitNo: 1,
        read: (unitNo, kind) async => kind == LessonStepKind.observe
            ? File(unitSpecFor(unitNo)!.dataFile!).readAsStringSync()
            : null,
        awardedKeys: () => const <String>{},
        openStep: (l, k, s, n) {},
        unlockAll: true,
        learned: () => learned,
      ),
    ),
  );

  testWidgets('学练闯三灯都亮后，课页有「下一课」入口，点开进下一课', (t) async {
    final first = lessonsOfUnit(1).first;
    await t.pumpWidget(listPage({learnLessonId(first), practiceDoneId(first)}));
    await t.pumpAndSettle();
    await tapVisible(t, find.byKey(const Key('math-lesson-1-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lesson-next')), findsNothing);
    await goBack(t);
    await t.pumpAndSettle();

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      listPage({
        learnLessonId(first),
        practiceDoneId(first),
        dareDoneId(first),
      }),
    );
    await t.pumpAndSettle();
    await tapVisible(t, find.byKey(const Key('math-lesson-1-1')));
    await t.pumpAndSettle();
    expect(find.textContaining('下一课：第 2 课', skipOffstage: false), findsOneWidget);
    await tapVisible(t, find.byKey(const Key('lesson-next'), skipOffstage: false));
    await t.pumpAndSettle();
    expect(find.textContaining('第 2 课'), findsWidgets);
    expect(find.byKey(const Key('lesson-step-challenge')), findsOneWidget);
  });

  testWidgets('结算页写「还没过」（0 星）时不记做完；答对拿到星才记', (t) async {
    Future<List<bool>> play(bool right) async {
      final calls = <bool>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            key: UniqueKey(),
            body: Unit01Page(
              items: const [],
              applyItems: items,
              startInApply: true,
              showConcepts: false,
              onSettled: calls.add,
            ),
          ),
        ),
      );
      await t.pump();
      for (var i = 0; i < 2; i++) {
        await t.tap(find.byKey(Key(right ? 'option-三位数' : 'option-两位数')));
        await t.pump();
        await t.tap(
          right ? find.byKey(const Key('math-next-item')) : find.text('我知道了'),
        );
        await t.pumpAndSettle();
      }
      await t.pumpAndSettle();
      return calls;
    }

    expect(await play(false), isEmpty);
    expect(await play(true), [true]);
  });
}
