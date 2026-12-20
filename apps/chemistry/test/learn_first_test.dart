import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/quiz_page.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:lelexue_chemistry/slices/u1_safety/heat_tube_animation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C-IN-12：先学后练学习框架（设计 docs/product/chemistry-learn-first-design.md）。
// 测试数据为测试专用占位，不是产品学习数据（产品数据见 C-IN-13）。
const _unit1 = {
  'source': '测试数据',
  'authored_by': 'human',
  'lessons': [
    {
      'lessonId': 'chemistry.g9.v1.u01.l1',
      'screens': [
        {'type': 'phenomenon', 'text': '蜡烛为什么会变短？'},
        {'type': 'card', 'text': '有新物质生成的变化是化学变化。'},
        {
          'type': 'check',
          'text': '',
          'check': {
            'stem': '冰融化是什么变化？',
            'options': ['物理变化', '化学变化'],
            'answer': 0,
            'replayScreen': 1,
          },
        },
        {
          'type': 'keypoints',
          'text': '',
          'keyPoints': ['物理变化没有新物质', '化学变化有新物质'],
        },
      ],
    },
  ],
};

class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key != 'assets/rj/g9a/learn/unit01.json') {
      throw FlutterError('missing $key');
    }
    final b = utf8.encode(jsonEncode(_unit1));
    return ByteData.sublistView(Uint8List.fromList(b));
  }
}

void main() {
  test('解析：合法数据通过；缺 source、越界重放屏被拒', () {
    final lib = parseLearnUnit(jsonEncode(_unit1));
    expect(lib['u01.l1']!.screens.length, 4);
    expect(lib['u01.l1']!.keyPoints.length, 2);
    final noSource = Map<String, Object?>.of(_unit1)..remove('source');
    expect(() => parseLearnUnit(jsonEncode(noSource)), throwsFormatException);
    final bad = jsonDecode(jsonEncode(_unit1)) as Map<String, dynamic>;
    final screens = (bad['lessons'] as List)[0]['screens'] as List;
    (screens[2]['check'] as Map)['replayScreen'] = 9;
    expect(() => parseLearnUnit(jsonEncode(bad)), throwsFormatException);
  });

  test('进度：学完与位置落盘，换实例可恢复', () async {
    final storage = InMemoryProgressStorage();
    final u = UserId('u-learn-1');
    final a = LearnProgress(storage: storage, userId: u);
    await a.savePosition('u01.l1', 2);
    final b = LearnProgress(storage: storage, userId: u);
    await b.load();
    expect(b.positionOf('u01.l1'), 2);
    await b.markLearned('u01.l1');
    final c = LearnProgress(storage: storage, userId: u);
    await c.load();
    expect(c.isLearned('u01.l1'), isTrue);
    expect(c.positionOf('u01.l1'), 0);
  });

  testWidgets('入口：先学后开放练习；小检查答错回看；学完开放', (tester) async {
    tester.view.physicalSize = const Size(800, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-learn-2'),
          subject: SubjectCode.chemistry,
          onExit: () {},
          learnBundle: _Bundle(),
        ),
      ),
    );
    final learn = find.byKey(const Key('chem-lesson-u01.l1-learn'));
    await findInEntry(tester, learn);
    expect(learn, findsOneWidget);
    expect(
      find.byKey(const Key('chem-lesson-u01.l1-practice-locked')),
      findsOneWidget,
    );
    // 没有学习数据的课不受影响。
    expect(find.byKey(const Key('chem-lesson-u01.l2-learn')), findsNothing);

    await tester.tap(learn);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-progress')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    // 小检查：答错回看第 2 屏，不出失败画面。
    await tester.tap(find.byKey(const Key('learn-option-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-check-wrong')), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(find.byKey(const Key('learn-next')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('learn-replay')));
    await tester.pumpAndSettle();
    expect(find.text('第 2 / 4 屏'), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learn-option-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-keypoint-1')), findsOneWidget);
    expect(find.byKey(const Key('learn-summary')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-finish')));
    await tester.pumpAndSettle();

    // 学完：知识卡册入口出现，练习开放。
    await tester.scrollUntilVisible(
      find.byKey(const Key('chem-album')),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('chem-album')), findsOneWidget);
    expect(
      find.byKey(const Key('chem-lesson-u01.l1-practice-locked')),
      findsNothing,
    );
  });

  testWidgets('labdemo 屏（u1_safety）播放加热试管演示并显示安全提示', (tester) async {
    final lesson = parseLearnUnit(
      jsonEncode({
        'source': '测试数据',
        'authored_by': 'human',
        'lessons': [
          {
            'lessonId': 'chemistry.g9.v1.u01.l2',
            'screens': [
              {
                'type': 'labdemo',
                'labId': 'u1_safety',
                'safety': '试管口不对人',
                'text': '加热演示',
              },
            ],
          },
        ],
      }),
    )['u01.l2']!;
    await tester.pumpWidget(
      MaterialApp(
        home: LearnPage(
          lesson: lesson,
          title: 't',
          progress: LearnProgress(
            storage: InMemoryProgressStorage(),
            userId: UserId('u-learn-lab'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(HeatTubeAnimation), findsOneWidget);
    expect(find.byKey(const Key('learn-safety')), findsOneWidget);
  });

  testWidgets('知识卡册只显示学完的课', (tester) async {
    final p = LearnProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-learn-3'),
    );
    final lib = parseLearnUnit(jsonEncode(_unit1));
    Widget album(Key k) => MaterialApp(
      home: KnowledgeAlbumPage(
        key: k,
        lessons: lib.values.toList(),
        progress: p,
        titleOf: (id) => id,
      ),
    );
    await tester.pumpWidget(album(const Key('a')));
    expect(find.text('已收集 0 / 1 张'), findsOneWidget);
    await p.markLearned('u01.l1');
    await tester.pumpWidget(album(const Key('b')));
    expect(find.byKey(const Key('album-card-u01.l1')), findsOneWidget);
  });

  testWidgets('练习联动：答对自动进下一题计连击；答错给回到学习并在末尾再来一次', (tester) async {
    Question q(String id, int ans) => Question(
      id: id,
      knowledgePointId: 'chemistry.g9.v1.u01.k001',
      level: 1,
      prompt: '题$id',
      options: const ['甲', '乙'],
      answerIndex: ans,
      explanation: '解释$id',
    );
    var back = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          title: 't',
          questions: [q('a', 0), q('b', 0), q('c', 0)],
          scoring: ChemistryScoring(userId: UserId('u-learn-4')),
          onBackToLearn: (_) async => back++,
        ),
      ),
    );
    await tester.tap(find.text('甲'));
    await tester.pump();
    expect(find.text('第 2 / 3 题'), findsOneWidget);
    await tester.tap(find.text('乙'));
    await tester.pump();
    expect(find.byKey(const Key('quiz-back-to-learn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('quiz-back-to-learn')));
    expect(back, 1);
    expect(find.text('第 2 / 4 题'), findsOneWidget);
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await tester.tap(find.text('甲'));
    await tester.pump();
    expect(find.text('第 4 / 4 题'), findsOneWidget);
    expect(find.text('题b'), findsOneWidget);
    await tester.tap(find.text('甲'));
    await tester.pump();
    expect(find.byKey(const Key('quiz-learned-summary')), findsOneWidget);
  });

  testWidgets('连续答错 2 题给回到学习的降档提示', (tester) async {
    Question q(String id) => Question(
      id: id,
      knowledgePointId: 'chemistry.g9.v1.u01.k001',
      level: 1,
      prompt: '题$id',
      options: const ['甲', '乙'],
      answerIndex: 0,
      explanation: '解释$id',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          title: 't',
          questions: [q('a'), q('b'), q('c')],
          scoring: ChemistryScoring(userId: UserId('u-learn-5')),
          onBackToLearn: (_) async {},
        ),
      ),
    );
    await tester.tap(find.text('乙'));
    await tester.pump();
    expect(find.byKey(const Key('quiz-step-down-hint')), findsNothing);
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await tester.tap(find.text('乙'));
    await tester.pump();
    expect(find.byKey(const Key('quiz-step-down-hint')), findsOneWidget);
  });

  testWidgets('labdemo 屏（u1_safety）可打开可操作演示', (tester) async {
    final lesson = parseLearnUnit(
      jsonEncode({
        'source': '测试数据',
        'authored_by': 'human',
        'lessons': [
          {
            'lessonId': 'chemistry.g9.v1.u01.l1',
            'screens': [
              {
                'type': 'labdemo',
                'labId': 'u1_safety',
                'text': '看演示',
                'safety': '注意安全',
              },
              {
                'type': 'keypoints',
                'keyPoints': ['要点一', '要点二', '要点三'],
              },
            ],
          },
        ],
      }),
    )['u01.l1']!;
    final progress = LearnProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-learn-6'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LearnPage(lesson: lesson, title: 't', progress: progress),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learn-open-labdemo')));
    await tester.pumpAndSettle();
    expect(find.text('U1 实验安全讲解'), findsOneWidget);
  });

  // C-IN-26：本课学习目标只来自数据；第一屏显示，其余屏与缺数据时不显示、不报错。
  testWidgets('学习目标：第一屏显示，缺数据不显示', (tester) async {
    final withGoal = jsonDecode(jsonEncode(_unit1)) as Map<String, dynamic>;
    (withGoal['lessons'] as List)[0]['goal'] = '学完你能分清物理变化和化学变化。';
    final lessonG = parseLearnUnit(jsonEncode(withGoal))['u01.l1']!;
    final lessonN = parseLearnUnit(jsonEncode(_unit1))['u01.l1']!;
    expect(lessonG.goal, '学完你能分清物理变化和化学变化。');
    expect(lessonN.goal, isNull);
    final p = LearnProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-learn-goal'),
    );
    Widget page(LearnLesson l, Key k) => MaterialApp(
      home: LearnPage(key: k, lesson: l, title: 't', progress: p),
    );
    await tester.pumpWidget(page(lessonG, const Key('g')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsOneWidget);
    expect(find.textContaining('学完你能分清'), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
    await tester.pumpWidget(page(lessonN, const Key('n')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
