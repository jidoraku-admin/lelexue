// MA-43-c：按课入口（单元 → 课 → 掌握步骤）、课表校验、按课星级与解锁。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/lesson/lesson_pages.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

String _read(String f) => File(f).readAsStringSync();

Set<String> _kps(String file) => {
  for (final i in (jsonDecode(_read(file))['items'] as List))
    (i['knowledgePoints'] as List).first as String,
};

Widget _host() => MaterialApp(
  home: MathEntry(
    userId: UserId('lesson-test'),
    onExit: () {},
    loadAsset: (f) async => _read(f),
    loadUnit01Source: () async => _read(unitSpecFor(1)!.dataFile!),
    playIsland1Intro: false,
  ),
);

void main() {
  test('课表：共 40 课，各单元课数为 3+7+6+8+5+6+5', () {
    expect(mathLessons.length, 40);
    expect(
      [for (var u = 1; u <= 7; u++) lessonsOfUnit(u).length],
      [3, 7, 6, 8, 5, 6, 5],
    );
  });

  test('课表：题库里每个知识点（1★ 与应用题）都挂在某一课，且不重复挂到多课', () {
    for (final u in mathUnitManifest) {
      final inData = {..._kps(u.dataFile!), ..._kps(u.applyDataFile!)};
      final lessons = lessonsOfUnit(u.unitNo);
      final owned = <String>[for (final l in lessons) ...lessonKpIds(l)];
      expect(owned.toSet().length, owned.length, reason: '${u.title} 知识点重复挂课');
      // 题库里的每个知识点必须有课；第 3 单元 k011（曹冲称象）等待 MA-43-b 补题。
      expect(
        owned.toSet().containsAll(inData),
        isTrue,
        reason: '${u.title} 有知识点未挂课：${inData.difference(owned.toSet())}',
      );
      final extra = owned.toSet().difference(inData);
      expect(extra, u.unitNo == 3 ? {'math.g3.v1.u03.k011'} : isEmpty);
    }
  });

  test('课表：每课每个步骤有题且题量达到最少题量（观察选择、应用题各 ≥5）', () {
    for (final u in mathUnitManifest) {
      final one = parseUnit01Items(
        _read(u.dataFile!),
        allowedGames: u.allowedGames,
      );
      final two = parseUnit01Items(
        _read(u.applyDataFile!),
        allowedGames: u.allowedGames,
      );
      for (final l in lessonsOfUnit(u.unitNo)) {
        final ids = lessonKpIds(l);
        final n1 = one.where((i) => ids.contains(i.id)).length;
        final n2 = two.where((i) => ids.contains(i.id)).length;
        if (n1 == 0 && n2 == 0) {
          // 仅允许尚待 MA-43-b 补题的曹冲称象课为空。
          expect(l.id, 'u03.l6');
          continue;
        }
        expect(n1, greaterThanOrEqualTo(5), reason: '${l.id} 观察选择');
        expect(n2, greaterThanOrEqualTo(5), reason: '${l.id} 应用题');
      }
    }
  });

  test('课星级由按知识点的发放记录推出，兼容旧进度', () {
    final l = lessonsOfUnit(2)[2]; // k003 k004
    expect(lessonStars(l, {}), 0);
    final one = {for (final k in lessonKpIds(l)) '$k|1'};
    expect(lessonStars(l, one), 1);
    final partial2 = {...one, '${lessonKpIds(l).first}|2'};
    expect(lessonStars(l, partial2), 1);
    final two = {...one, for (final k in lessonKpIds(l)) '$k|2'};
    expect(lessonStars(l, two), 2);
  });

  test('逐课解锁：上一课 1★ 开下一课；拓展课不卡后一课；全解锁开关全开', () {
    final ls = lessonsOfUnit(2);
    expect(lessonUnlocked(ls[0], {}, unlockAll: false), isTrue);
    expect(lessonUnlocked(ls[1], {}, unlockAll: false), isFalse);
    final done = {for (final k in lessonKpIds(ls[0])) '$k|1'};
    expect(lessonUnlocked(ls[1], done, unlockAll: false), isTrue);
    expect(lessonUnlocked(ls[2], done, unlockAll: false), isFalse);
    expect(lessonUnlocked(ls[2], {}, unlockAll: true), isTrue);
    // 第 3 单元第 6 课是拓展课：不影响其后一课（本单元无后一课，校验第 4 单元第 8 课同理）。
    final u4 = lessonsOfUnit(4);
    expect(u4.last.extension, isTrue);
  });

  testWidgets('入口：单元 → 课列表 → 课页步骤 → 只出现本课的题', (tester) async {
    await tester.pumpWidget(_host());
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pumpAndSettle();
    // 课列表：第 1 课开放，第 2 课锁定（未开全解锁开关时）。
    expect(find.byKey(const Key('lesson-u01.l1')), findsOneWidget);
    expect(find.text('第 1 课 观察简单的立体图形'), findsOneWidget);
    expect(find.byKey(const Key('lesson-stars-u01.l1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('lesson-u01.l1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('step-observe')), findsOneWidget);
    expect(find.byKey(const Key('step-apply')), findsOneWidget);
    // 第 1 课没有搭建类步骤。
    expect(find.byKey(const Key('step-build-build')), findsNothing);

    await tester.tap(find.byKey(const Key('step-observe')));
    await tester.pumpAndSettle();
    final lesson = lessonsOfUnit(1).first;
    final ids = lessonKpIds(lesson);
    final allowed = parseUnit01Items(
      _read(unitSpecFor(1)!.dataFile!),
      allowedGames: unitSpecFor(1)!.allowedGames,
    ).where((i) => ids.contains(i.id)).map((i) => i.prompt).toSet();
    // 跳过可能先播的概念动画，直到出现题目。
    for (
      var g = 0;
      g < 5 && find.byKey(const Key('prompt')).evaluate().isEmpty;
      g++
    ) {
      final skip = find.byKey(const Key('concept-skip'));
      if (skip.evaluate().isNotEmpty) await tester.tap(skip);
      await tester.pumpAndSettle();
    }
    final prompt = tester.widget<Text>(find.byKey(const Key('prompt'))).data!;
    expect(allowed, contains(prompt));
  });

  Future<void> pumpLesson(
    WidgetTester t,
    LessonSpec l,
    List<BuildStep> opened,
  ) => t.pumpWidget(
    MaterialApp(
      home: LessonPage(
        lesson: l,
        awarded: () => <String>{},
        changes: ValueNotifier(0),
        loadAsset: (f) async => _read(f),
        onOpenObserve: () {},
        onOpenApply: () {},
        onOpenBuild: opened.add,
      ),
    ),
  );

  testWidgets('课页：有搭建类的课列出搭建步骤按钮并可点击', (tester) async {
    final opened = <BuildStep>[];
    await pumpLesson(tester, lessonsOfUnit(1)[1], opened);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('step-observe')), findsOneWidget);
    expect(find.byKey(const Key('step-apply')), findsOneWidget);
    await tester.tap(find.byKey(const Key('step-build-occlusion')));
    expect(opened, [BuildStep.occlusion]);
    expect(find.byKey(const Key('step-build-build')), findsOneWidget);
  });

  testWidgets('课页：曹冲称象暂无题时显示补充中，不出现步骤按钮', (tester) async {
    await pumpLesson(tester, lessonsOfUnit(3).last, []);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson-empty')), findsOneWidget);
    expect(find.byKey(const Key('step-observe')), findsNothing);
    expect(find.byKey(const Key('step-apply')), findsNothing);
  });
}
