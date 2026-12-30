import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

// PH-IN-177：360×640 整课走查——按钮不盖题干，「学」第 3、4 屏不被底栏截断。
void main() {
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('测量小车平均速度：三个按钮随内容滚动，不盖住题干', (t) async {
    phone(t);
    await t.pumpWidget(
      MaterialApp(
        home: P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
      ),
    );
    await t.pumpAndSettle();
    final k2 = find.byKey(const Key('concept-k2-open'));
    final k6 = find.byKey(const Key('concept-k6-open'));
    final progress = find.textContaining('第 1 /');
    expect(k2, findsOneWidget);
    // 按钮与题干同在一个滚动区，互不重叠（按钮在上，题干在下）。
    expect(
      t.getBottomLeft(k6).dy,
      lessThanOrEqualTo(t.getTopLeft(progress).dy),
    );
    // 滚动后按钮随内容离开，题干上移，不再有悬浮层压着文字。
    final before = t.getTopLeft(progress).dy;
    await t.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -150),
    );
    await t.pumpAndSettle();
    expect(t.getTopLeft(progress).dy, lessThan(before));
  });

  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final lesson = parseLearnChapter(
    File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
  ).firstWhere((l) => l.lessonId == 'ch01-l4');

  Future<void> open(WidgetTester t, int screen) async {
    phone(t);
    await t.pumpWidget(
      MaterialApp(
        home: LearnLessonPage(
          title: '速度的测量',
          lesson: lesson,
          texts: texts,
          initialScreen: screen,
          simBuilder: (_) => const SizedBox(height: 10),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  double barTop(WidgetTester t) =>
      t.getTopLeft(find.byKey(const Key('learn-prev'))).dy;

  testWidgets('学第 3 屏（v=s/t）矮屏用缩小字号，高屏恢复正常字号', (t) async {
    await open(t, 2);
    final text = find.textContaining('测速度要用刻度尺');
    expect(t.widget<Text>(text).style!.fontSize, 16);
    expect(
      t.widget<Text>(find.byKey(const Key('learn-formula'))).style!.fontSize,
      24,
    );
    t.view.physicalSize = const Size(390, 1100);
    await t.pumpAndSettle();
    expect(t.widget<Text>(text).style!.fontSize, 18); // 舞台气泡：矮屏 16、正常 18
  });

  testWidgets('学第 4 屏选项全部露在底栏之上', (t) async {
    await open(t, 3);
    final last = find.byKey(const Key('learn-option-2'));
    expect(last, findsOneWidget);
    expect(t.getBottomLeft(last).dy, lessThanOrEqualTo(barTop(t)));
  });
}
