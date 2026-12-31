import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/after_class_items.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/option_shuffle.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

/// CH-201：知识卡册改为答题领卡。
final _after = parseAfterClassItems(
  jsonDecode(
    File('$testVolumeDir/chinese-after-class-items.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>,
);
AfterClassLesson _a(int n) => _after.firstWhere((e) => e.lesson == n);

const _l1 = LessonLearn(lesson: 1, title: '第1课', screens: [], keyPoints: ['甲']);
const _l2 = LessonLearn(lesson: 2, title: '第2课', screens: [], keyPoints: ['乙']);

Widget _page({
  required int lesson,
  bool claimed = false,
  required VoidCallback onClaim,
}) => MaterialApp(
  home: LearnPage(
    lesson: lesson == 1 ? _l1 : _l2,
    onComplete: () {},
    cardQuiz: _a(lesson),
    cardClaimed: claimed,
    onClaimCard: onClaim,
  ),
);

int _rightIdx(int lesson) {
  final it = _a(lesson).group.items
      .firstWhere((i) => i.options.length >= 2 && i.answer != null);
  return shuffleOptions(
    'card-quiz-${it.id}',
    it.options,
    it.options.indexOf(it.answer!),
  ).answerIndex;
}

Future<void> _toSummary(WidgetTester t) async {
  final skip = find.byKey(const ValueKey('learn-skip'));
  if (skip.evaluate().isNotEmpty) {
    await t.tap(skip);
    await t.pumpAndSettle();
  }
  // 舞台卡（小雅 + 气泡）占了顶部，课后题选项可能在屏外：先滑到可见再点。
  final q = find.byKey(const ValueKey('card-quiz-option-0'));
  if (q.evaluate().isNotEmpty) {
    await t.ensureVisible(q);
    await t.pumpAndSettle();
  }
}

void main() {
  testWidgets('答对领卡并出现「得到一张要点卡」', (t) async {
    var n = 0;
    await t.pumpWidget(_page(lesson: 1, onClaim: () => n++));
    await _toSummary(t);
    expect(find.byKey(const ValueKey('card-quiz-q')), findsOneWidget);
    await t.tap(find.byKey(ValueKey('card-quiz-option-${_rightIdx(1)}')));
    await t.pumpAndSettle();
    expect(n, 1);
    expect(find.textContaining('得到一张要点卡'), findsOneWidget);
  });

  testWidgets('答错出讲解、可再答，不领卡；再答对才领', (t) async {
    var n = 0;
    await t.pumpWidget(_page(lesson: 1, onClaim: () => n++));
    await _toSummary(t);
    final right = _rightIdx(1);
    final wrong = right == 0 ? 1 : 0;
    await t.tap(find.byKey(ValueKey('card-quiz-option-$wrong')));
    await t.pumpAndSettle();
    expect(n, 0);
    expect(find.byKey(const ValueKey('card-quiz-wrong')), findsOneWidget);
    expect(find.textContaining(_a(1).cards.first.method), findsOneWidget);
    expect(find.textContaining('得到一张要点卡'), findsNothing);
    await t.tap(find.byKey(ValueKey('card-quiz-option-$right')));
    await t.pumpAndSettle();
    expect(n, 1);
    expect(find.textContaining('得到一张要点卡'), findsOneWidget);
  });

  testWidgets('跳到要点不领卡；已领过的课不再出题', (t) async {
    var n = 0;
    await t.pumpWidget(_page(lesson: 1, onClaim: () => n++));
    await _toSummary(t);
    expect(n, 0);
    expect(find.byKey(const ValueKey('card-quiz-q')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_page(lesson: 1, claimed: true, onClaim: () => n++));
    await _toSummary(t);
    expect(find.byKey(const ValueKey('card-quiz-q')), findsNothing);
    expect(find.byKey(const ValueKey('card-have')), findsOneWidget);
  });

  testWidgets('领一张后空槽与剩余张数仍显示', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: KnowledgeCardBookPage(
          lessons: const [_l1, _l2],
          claimed: (n) => n == 1,
          cardFor: _a,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('card-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('card-locked-2')), findsOneWidget);
    expect(find.text('已领 1 张，还差 1 张'), findsOneWidget);
    expect(find.textContaining('翻到最后一屏'), findsNothing);
  });

  testWidgets('空册文案与新规则一致', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: KnowledgeCardBookPage(
          lessons: const [_l1, _l2],
          claimed: (_) => false,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('cards-empty')), findsOneWidget);
    expect(find.textContaining('答对一道课后题'), findsWidgets);
    expect(find.textContaining('翻到最后一屏'), findsNothing);
  });

  testWidgets('每课卡内容各不相同（第 1 课与第 2 课）', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: KnowledgeCardBookPage(
          lessons: const [_l1, _l2],
          claimed: (_) => true,
          cardFor: _a,
        ),
      ),
    );
    expect(_a(1).cards.first.point, isNot(_a(2).cards.first.point));
    expect(find.textContaining(_a(1).cards.first.point), findsOneWidget);
    expect(find.textContaining(_a(2).cards.first.point), findsOneWidget);
  });
}
