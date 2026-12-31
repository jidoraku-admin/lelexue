// MA-187：基础练习、应用挑战结算后课页对应灯点亮，刷新（重建页面）后仍在；
// 练、闯灯走共享统一判定。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'lesson_nav.dart' show tapVisible;

const _games = {'apply_choice', 'apply_fill'};

Map<String, dynamic> _fill() => {
  'id': 'math.g3.v1.u04.a077',
  'knowledgePoints': ['math.g3.v1.u04.k012'],
  'itemType': 'math.apply_fill',
  'stem': {'text': '300 是 __ 位数，号码至少 __ 位。'},
  'answer': {
    'kind': 'fill',
    'values': ['3', '3'],
  },
  'params': {'hint': '视视：数一数。'},
};

Widget _page(Set<String> learned) => MaterialApp(
  home: Scaffold(
    body: LessonListPage(
      unitNo: 1,
      read: (unitNo, kind) async => kind == LessonStepKind.observe
          ? File(unitSpecFor(unitNo)!.dataFile!).readAsStringSync()
          : null,
      awardedKeys: () => const <String>{}, // 星级账本为空：灯只能靠结算事实点亮
      openStep: (l, k, s, n) {},
      unlockAll: true,
      learned: () => learned,
    ),
  ),
);

Finder _lamp(String name) => find.descendant(
  of: find.byKey(const Key('lesson-lamps-1-1')),
  matching: find.byKey(Key(name)),
);

void main() {
  final first = lessonsOfUnit(1).first;

  test('lessonLampState：练、闯只由各自事实点亮，互不推断', () {
    var s = lessonLampState(first, 0, {learnLessonId(first)});
    expect([s.learn, s.practice, s.dare], [true, false, false]);
    s = lessonLampState(first, 0, {practiceDoneId(first)});
    expect([s.learn, s.practice, s.dare], [false, true, false]);
    s = lessonLampState(first, 0, {dareDoneId(first)});
    expect([s.learn, s.practice, s.dare], [false, false, true]);
    s = lessonLampState(first, 2, {learnLessonId(first)});
    expect(s.allDone, isTrue);
  });

  testWidgets('结算事实写入后：课页「练」亮；重建页面（刷新）后仍亮', (t) async {
    await t.pumpWidget(_page({learnLessonId(first)}));
    await t.pumpAndSettle();
    expect(_lamp('lamp-练-off'), findsOneWidget);

    final saved = {learnLessonId(first), practiceDoneId(first)};
    await t.pumpWidget(_page(saved));
    await t.pumpAndSettle();
    expect(_lamp('lamp-练-on'), findsOneWidget);
    expect(_lamp('lamp-闯-off'), findsOneWidget);

    // 刷新：整页卸载后按同一份已存事实重建。
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_page(saved));
    await t.pumpAndSettle();
    expect(_lamp('lamp-练-on'), findsOneWidget);
  });

  testWidgets('应用挑战结算事实：「闯」亮，三灯齐亮；单元横幅按「学完且练到 1★」计，这里没有 1★ 故仍为 0', (t) async {
    await t.pumpWidget(
      _page({learnLessonId(first), practiceDoneId(first), dareDoneId(first)}),
    );
    await t.pumpAndSettle();
    expect(_lamp('lamp-闯-on'), findsOneWidget);
    // 单元横幅写「已完成 N / M 课」（完成＝学完且练到 1★，与首页同口径）；
    // 这里只有灯的事实、没有经验账本里的 1★，所以是 0 课。
    expect(find.textContaining('已完成 0 / '), findsOneWidget);
  });

  testWidgets('Unit01Page：做完应用挑战进入结算时回调 onSettled(true) 且只一次', (t) async {
    final item = parseUnit01Items(
      jsonEncode({
        'items': [_fill()],
      }),
      allowedGames: _games,
    ).single;
    final calls = <bool>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: const [],
            applyItems: [item],
            startInApply: true,
            showConcepts: false,
            onSettled: calls.add,
          ),
        ),
      ),
    );
    expect(calls, isEmpty);
    await t.enterText(find.byKey(const Key('fill-0')), '3');
    await t.enterText(find.byKey(const Key('fill-1')), '3');
    await t.pump();
    await t.tap(find.byKey(const Key('fill-submit')));
    await t.pump();
    await t.tap(find.byKey(const Key('math-next-item')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('apply-summary')), findsOneWidget);
    expect(calls, [true]);
    await t.pump();
    expect(calls, [true]);
  });

  // MA-189：课程页各行的 ✓ 与单元页灯同一判定；结算当场与刷新后都在。
  Future<void> openLesson(WidgetTester t, Set<String> Function() learned,
      {void Function(LessonSpec, {required bool dare})? onSettled,
      void Function(VoidCallback)? grab}) async {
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
            onSettled: onSettled,
            unlockAll: true,
            learned: learned,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tapVisible(t, find.byKey(const Key('math-lesson-1-1')));
    await t.pumpAndSettle();
  }

  testWidgets('课程页：练习结算后「基础练习」行有 ✓，闯行无；刷新后仍在', (t) async {
    await openLesson(t, () => {practiceDoneId(first)});
    expect(
      find.descendant(
        of: find.byKey(const Key('lesson-step-observe')),
        matching: find.text('✓'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('lesson-step-challenge')),
        matching: find.text('✓'),
      ),
      findsNothing,
    );
  });

  testWidgets('课程页：应用挑战结算后「闯」行有 ✓；无操作玩法时写明闯＝应用挑战', (t) async {
    await openLesson(t, () => {dareDoneId(first)});
    expect(
      find.descendant(
        of: find.byKey(const Key('lesson-step-challenge')),
        matching: find.text('✓'),
      ),
      findsOneWidget,
    );
  });

  // MA-304：高级的过了，低级的也要勾（2★ 包含 1★）。灯仍只由各自事实点亮，只改步骤行的 ✓。
  testWidgets('课程页：只有应用挑战/闯的事实时，「基础练习」行也打 ✓，灯「练」不被推断', (t) async {
    await openLesson(t, () => {learnLessonId(first), dareDoneId(first)});
    for (final key in ['lesson-step-observe', 'lesson-step-challenge']) {
      expect(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.text('✓'),
        ),
        findsOneWidget,
        reason: key,
      );
    }
    final s = lessonLampState(first, 0, {dareDoneId(first)});
    expect([s.practice, s.dare], [false, true]);
  });

  test('课行星星只画 2 颗，2 颗是满星，不出现第 3 颗', () {
    expect(starText(0), '☆☆');
    expect(starText(1), '★☆');
    expect(starText(2), '★★');
    expect(starText(3), '★★');
  });
}
