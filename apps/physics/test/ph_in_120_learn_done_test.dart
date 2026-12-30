import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-120 ⑦：点「学完了」先出完成反馈，确认后才回列表。
const _raw =
    '{"source":"t","authored_by":"human","lessons":[{"lessonId":"ch01-l1","screens":[{"type":"keypoints","keyPoints":["甲","乙","丙"]}]}]}';

void main() {
  testWidgets('学完了先弹完成反馈，再回到上一页', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    final lesson = parseLearnChapter(_raw).first;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              key: const Key('open'),
              onPressed: () => Navigator.of(c).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      LearnLessonPage(title: '课', lesson: lesson, texts: texts),
                ),
              ),
              child: const Text('开'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('open')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-done')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-done-dialog')), findsOneWidget);
    expect(find.text('这一课学完啦！'), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-done-practice')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-done')), findsNothing);
    expect(find.byKey(const Key('open')), findsOneWidget);
    // 「去练习」让学页带着 true 回到上一页，入口据此直接打开本课练习（PH-IN-212）。
  });
}
