// MA-204/205/208：答错回到讲该点的屏、换同点备用题、课末按点小结并登记 1/3/7/15 天复习。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/mastery_loop.dart';
import 'package:shared/spaced_review/spaced_review.dart';
import 'package:lelexue_math/learn/review_schedule_store.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

const _a = 'math.g3.v1.u01.k001';
const _b = 'math.g3.v1.u01.k002';

const _learnJson = '''
{"unit":1,"lessons":[{"lessonId":"math.g3.v1.u01.l01",
 "kpNames":{"$_a":"从正面看","$_b":"从侧面看"},
 "screens":[
 {"type":"scene","text":"引入","kps":["$_a","$_b"]},
 {"type":"method","text":"讲甲点","kps":["$_a"]},
 {"type":"method","text":"讲乙点","kps":["$_b"]},
 {"type":"keypoints","text":"要点","keyPoints":["x"],"kps":["$_a","$_b"]}
]}]}''';

Unit01Item _q(String kp, String id, {String? explanation}) => Unit01Item(
  id: kp,
  sourceId: id,
  game: 'other_game',
  prompt: '题$id',
  answer: '对',
  distractors: const ['错'],
  hint: '提示$id',
  explanation: explanation,
);

void main() {
  test('screenFor：按知识点回到讲该点的屏，找不到回第一屏', () {
    final l = parseLearnUnit(_learnJson)['math.g3.v1.u01.l01']!;
    expect(l.screenFor(_a), 1);
    expect(l.screenFor(_b), 2);
    expect(l.screenFor('math.g3.v1.u01.k999'), 0);
    expect(l.kpNames[_b], '从侧面看');
  });

  test('kp 号正则只许 v1/v2', () {
    expect(isValidKnowledgePointId('math.g3.v1.u01.k001'), isTrue);
    expect(isValidKnowledgePointId('math.g3.v2.u12.k001'), isTrue);
    expect(isValidKnowledgePointId('math.g3.v3.u01.k001'), isFalse);
    expect(isValidKnowledgePointId('math.g3.v10.u01.k001'), isFalse);
  });

  testWidgets('答错：回讲该点的屏；换同点备用题，不是原题；解析显示；课末按点小结并登记复习', (t) async {
    t.view.physicalSize = const Size(800, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final lesson = parseLearnUnit(_learnJson)['math.g3.v1.u01.l01']!;
    final items = [
      _q(_a, 'a1', explanation: '因为从正面看是这样'),
      _q(_b, 'b1'),
    ];
    final variants = [_q(_a, 'a-v1'), _q(_a, 'a-v2'), _q(_b, 'b-v1')];
    final backs = <int>[];
    LessonSummary? summary;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: items,
            variantItems: variants,
            learnLesson: lesson,
            onBackToLearn: backs.add,
            onLessonSummary: (s) => summary = s,
            groupSize: null,
            showConcepts: false,
          ),
        ),
      ),
    );
    // 第 1 题（甲点）答错：有解析，「回到学习」跳到讲甲点的屏（序号 1）。
    expect(find.text('题a1'), findsOneWidget);
    await t.tap(find.byKey(const Key('option-错')));
    await t.pump();
    expect(find.textContaining('解析：因为从正面看是这样'), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-back')));
    await t.pump();
    expect(backs, [1]);
    await t.tap(find.text('我知道了'));
    await t.pump();
    // 答错后紧接着补做的是同点备用题，不是原题，也不是顺序的下一题。
    expect(find.text('题a-v1'), findsOneWidget);
    expect(find.text('题a1'), findsNothing);
    expect(find.text('补做同一个点的另一道题'), findsOneWidget);
    await t.tap(find.byKey(const Key('option-对')));
    await t.pump();
    await t.tap(find.byKey(const Key('math-next-item')));
    await t.pump();
    // 第 2 题（乙点）答错：回乙点屏（序号 2），接着补做乙点备用题；进度仍是「第 2 / 2 题」。
    expect(find.text('题b1'), findsOneWidget);
    expect(find.text('第 2 / 2 题'), findsOneWidget);
    await t.tap(find.byKey(const Key('option-错')));
    await t.pump();
    await t.tap(find.byKey(const Key('learn-back')));
    await t.pump();
    expect(backs, [1, 2]);
    await t.tap(find.text('我知道了'));
    await t.pump();
    expect(find.text('题b-v1'), findsOneWidget);
    await t.tap(find.byKey(const Key('option-对')));
    await t.pump();
    await t.tap(find.byKey(const Key('math-next-item')));
    await t.pumpAndSettle();
    // 课末：按点小结，只含做过的点。
    expect(find.byKey(const Key('summary')), findsOneWidget);
    // MA-191：「一次答对」分母只算本轮实际题数（2 题），不含补做的备用题。
    expect(find.text('本轮答对 0 / 2 题'), findsOneWidget);
    expect(find.text('从正面看'), findsWidgets);
    expect(summary, isNotNull);
    expect(summary!.points.map((p) => p.knowledgePointId), [_a, _b]);
    // 每点只记第一次作答（答错），不靠补做刷成掌握；没达标的点不登记复习。
    final reg = summary!.reviewsToRegister(
      scheduler: DefaultSpacedReviewScheduler(),
      existing: const {},
      today: DateTime(2026, 12, 30),
    );
    expect(reg.keys, summary!.masteredIds.toSet());
  });

  test('课末登记：掌握的点按 1/3/7/15 天复习，本地存取', () async {
    final run = MasteryRun();
    for (var i = 0; i < 4; i++) {
      run.record(PointAnswer(knowledgePointId: _a, questionId: 'q$i', correct: true));
    }
    final s = run.summary([_a]);
    expect(s.masteredIds, [_a]);
    final today = DateTime(2026, 12, 30);
    final reviews = s.reviewsToRegister(
      scheduler: DefaultSpacedReviewScheduler(),
      existing: const {},
      today: today,
    );
    final sched = DefaultSpacedReviewScheduler();
    expect(reviews[_a]!.dueDay, DateTime(2026, 12, 31));
    expect(sched.params.intervalDays, [1, 3, 7, 15]);
    final repo = ReviewScheduleRepository(
      InMemoryProgressStorage(),
      userId: UserId('u1'),
    );
    expect(await repo.save(reviews), isTrue);
    final back = await repo.load();
    expect(back[_a]!.dueDay, reviews[_a]!.dueDay);
    expect(dueReviewCount(back, today), 0);
    expect(dueReviewCount(back, today.add(const Duration(days: 1))), 1);
  });

  group('数据', () {
    final dir = Directory('assets/pep/g3a/data');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('-variants.json'))
        .toList();

    test('备用题：id 唯一、点合法、选项互异、答案在范围内', () {
      expect(files, hasLength(7));
      final ids = <String>{};
      for (final f in files) {
        final j = jsonDecode(f.readAsStringSync()) as Map;
        final all = [
          for (final k in ['items', 'questions'])
            if (j[k] is List) ...(j[k] as List),
        ];
        expect(all, isNotEmpty, reason: f.path);
        for (final e in all.cast<Map>()) {
          expect(ids.add(e['id'] as String), isTrue, reason: 'id 重复 ${e['id']}');
          expect(e['variant'], isTrue);
          final kp = (e['knowledgePoints'] as List).first as String;
          expect(isValidKnowledgePointId(kp), isTrue, reason: kp);
          final opts = [for (final o in e['options'] as List) (o as Map)['text']];
          expect(opts.toSet().length, opts.length, reason: '${e['id']} 选项重复');
          final idx = (e['answer'] as Map)['index'] as int;
          expect(idx, inInclusiveRange(0, opts.length - 1));
          expect((e['explanation'] as Map)['text'], isNotEmpty);
        }
      }
    });

    test('学习屏：每屏有合法 kps，每课每点都有屏可回', () {
      for (var u = 1; u <= 7; u++) {
        final raw = File('assets/pep/g3a/learn/unit0$u.json').readAsStringSync();
        final lessons = parseLearnUnit(raw);
        expect(lessons, isNotEmpty);
        for (final l in lessons.values) {
          expect(l.kpNames, isNotEmpty, reason: l.lessonId);
          for (final s in l.screens) {
            expect(s.kps, isNotEmpty, reason: l.lessonId);
            for (final kp in s.kps) {
              expect(l.kpNames.containsKey(kp), isTrue, reason: '$kp 不在 ${l.lessonId}');
            }
          }
          for (final kp in l.kpNames.keys) {
            expect(l.screenFor(kp), greaterThanOrEqualTo(0));
          }
        }
      }
    });
  });
}
