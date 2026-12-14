// CH-63-c：按课组织的入口与进度口径。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_unit1_adapter.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

ChineseUnitData _unit(int n) => ChineseUnitData.fromJson(
  jsonDecode(File('assets/data/chinese-unit$n.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('forLesson：各步题目只含本课，且各课合计等于单元总数', () {
    final d = _unit(1);
    for (final l in chineseTextbookLessons[1]!) {
      final ld = d.forLesson(l.no);
      for (final p in ld.matchPairs) {
        expect(d.lessonOf[p.id], l.no);
      }
      for (final q in ld.sentenceFills) {
        expect(d.lessonOf[q.id], l.no);
      }
      for (final q in ld.transferFills) {
        expect(d.lessonOf[q.id], l.no);
      }
      for (final t in ld.fallingTargets) {
        expect(d.lessonOf[t.id], l.no);
      }
      expect(d.lessonCounts(l.no)['match'], ld.matchPairs.length);
    }
    var total = 0;
    for (final l in chineseTextbookLessons[1]!) {
      total += d.forLesson(l.no).matchPairs.length;
    }
    expect(total, d.matchPairs.length);
  });

  test('偏旁选字按课：答案取本课的字，干扰项取本单元其他字', () {
    final d = _unit(1);
    final qs = buildRadicalPickQuestions(d, lesson: 1);
    expect(qs, isNotEmpty);
    for (final q in qs) {
      expect(d.lessonOf[q.answer.id], 1);
      expect(q.options.length, greaterThan(1));
    }
  });

  test('接龙题带课次', () {
    final raw = File('assets/data/chinese-unit1-wordchain-items.json');
    final rounds = parseWordChainRounds(
      jsonDecode(raw.readAsStringSync()) as Map<String, dynamic>,
    );
    expect(rounds.every((r) => r.lesson != null), isTrue);
  });

  group('进度口径', () {
    test('新键与旧整单元键都算该课已完成', () {
      expect(lessonStepDone({'lesson4.match'}, 4, 'match'), isTrue);
      expect(lessonStepDone({'lesson4.match'}, 5, 'match'), isFalse);
      expect(lessonStepDone({'match'}, 5, 'match'), isTrue);
      expect(lessonStepDone(null, 1, 'match'), isFalse);
    });

    test('单元完成：旧七步全完成不回退；新口径要求每课一步加阅读', () {
      expect(
        lessonUnitComplete({...chineseSteps}, [1, 2, 3], chineseSteps),
        isTrue,
      );
      expect(
        lessonUnitComplete(
          {'lesson1.match', 'lesson2.falling', 'lesson3.transfer', 'reading'},
          [1, 2, 3],
          chineseSteps,
        ),
        isTrue,
      );
      expect(
        lessonUnitComplete(
          {'lesson1.match', 'lesson2.falling', 'reading'},
          [1, 2, 3],
          chineseSteps,
        ),
        isFalse,
      );
      expect(
        lessonUnitComplete(
          {'lesson1.match', 'lesson2.falling', 'lesson3.match'},
          [1, 2, 3],
          chineseSteps,
        ),
        isFalse,
      );
      expect(lessonUnitComplete(null, [1], chineseSteps), isFalse);
    });
  });

  testWidgets('入口：单元下列出课，点课展开该课六个步骤；单元阅读在课列表之后', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 3000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('s-lesson'),
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () async => _unit(1),
        ),
      ),
    );
    await t.pumpAndSettle();
    for (final l in chineseTextbookLessons[1]!) {
      expect(find.byKey(ValueKey('lesson-${l.no}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('step-lesson1.match')), findsNothing);
    await t.tap(find.byKey(const ValueKey('lesson-2')));
    await t.pumpAndSettle();
    for (final s in chineseLessonSteps) {
      final k = ValueKey('step-lesson2.$s');
      expect(find.byKey(k), findsOneWidget, reason: s);
    }
    expect(find.byKey(const ValueKey('step-reading')), findsOneWidget);
  });
}
