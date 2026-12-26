import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// 走查：偏高视口里检查屏、动手屏内容不能整块往下沉，上方留出大片空白。
void main() {
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final lesson = parseLearnChapter(
    File('assets/pep/g8a/learn/ch03.json').readAsStringSync(),
  ).firstWhere((l) => l.lessonId == 'ch03-l3');

  Future<double> topOfContent(WidgetTester t, int screen, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnLessonPage(
          title: 't',
          lesson: lesson,
          texts: texts,
          initialScreen: screen,
          simBuilder: (_) => const SizedBox(height: 10),
        ),
      ),
    );
    await t.pumpAndSettle();
    return t.getTopLeft(find.byKey(const Key('learn-speaker'))).dy;
  }

  testWidgets('检查屏在 390×1100 内容靠上，不留大片空白', (t) async {
    final tall = await topOfContent(t, 4, const Size(390, 1100));
    final normal = await topOfContent(t, 4, const Size(390, 844));
    expect(tall, lessThan(normal + 20), reason: '偏高视口不应把内容往下推');
  });

  testWidgets('动手屏在 390×1100 内容靠上', (t) async {
    final tall = await topOfContent(t, 1, const Size(390, 1100));
    final normal = await topOfContent(t, 1, const Size(390, 844));
    expect(tall, lessThan(normal + 20));
  });
}
