import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

// PH-IN-42：单元页每章用自己的缩略图；课内「学」页顶部有进度游标。
void main() {
  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    final w = size.width.toInt();
    testWidgets('单元页每章有各自缩略图（$w 宽）', (t) async {
      t.view.physicalSize = Size(size.width, 6000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            expandPractice: true,
            userId: UserId('test-student'),
            subject: SubjectCode.physics,
            onExit: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      final cat = PhysicsCatalog.current;
      final seen = <String>{};
      for (var ch = 1; ch <= cat.unitCount; ch++) {
        final thumb = find.byKey(Key('chapter-thumb-$ch'));
        expect(thumb, findsOneWidget, reason: '第 $ch 章缺缩略图');
        expect(
          // 章场景图（Image）优先，缺图回退目录登记的 SVG。
          find.descendant(
            of: thumb,
            matching: find.byWidgetPredicate((w) => w is SvgPicture || w is Image),
          ),
          findsOneWidget,
        );
        seen.add(cat.thumbAsset(ch));
      }
      expect(seen.length, cat.unitCount, reason: '不同单元不得共用同一张图');
    });

    testWidgets('「学」页有进度游标（$w 宽）', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final texts = parseLearnTexts(
        File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
      );
      final lesson = parseLearnChapter(
        '{"source":"测试","authored_by":"human","lessons":[{"lessonId":"a",'
        '"screens":[{"type":"phenomenon","text":"一"},'
        '{"type":"phenomenon","text":"二"}]}]}',
      ).first;
      await t.pumpWidget(
        MaterialApp(
          home: LearnLessonPage(title: 't', lesson: lesson, texts: texts),
        ),
      );
      await t.pumpAndSettle();
      LessonScaffold sc() =>
          t.widget<LessonScaffold>(find.byType(LessonScaffold));
      expect(sc().phase, 0);
      expect(sc().total, 2);
      expect(sc().step, 1);
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pumpAndSettle();
      expect(sc().step, 2);
    });

    testWidgets('「学」页纯文字屏内容居中，不贴顶（$w 宽）', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final texts = parseLearnTexts(
        File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
      );
      final lesson = parseLearnChapter(
        '{"source":"测试","authored_by":"human","lessons":[{"lessonId":"a",'
        '"screens":[{"type":"phenomenon","text":"居中测试"}]}]}',
      ).first;
      await t.pumpWidget(
        MaterialApp(
          home: LearnLessonPage(title: 't', lesson: lesson, texts: texts),
        ),
      );
      await t.pumpAndSettle();
      final y = t.getCenter(find.text('居中测试')).dy;
      expect(y, greaterThan(size.height * 0.3), reason: '文字不应贴在上半屏顶部');
    });
  }
}
