import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_explain.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_demo.dart';

// PH-IN-40：学页接入共通讲解播放器；缺片显示文字讲解兜底。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[
{"lessonId":"a","screens":[{"type":"phenomenon","text":"现象一"},{"type":"phenomenon","text":"现象二"}]}]}
''';

void main() {
  final scripts = parseExplainScripts(
    File('assets/pep/g8a/explain/explain_scripts.json').readAsStringSync(),
  );
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  test('24 课讲解数据都能解析，三问非空', () {
    expect(scripts.length, 24);
    for (final l in scripts.values) {
      expect(l.script.what, isNotEmpty);
      expect(l.script.demo, isNotEmpty);
    }
  });
  test('24 课都带演示模板数据，且通过共通校验', () {
    for (final l in scripts.values) {
      expect(l.demo, isNotNull, reason: l.lessonId);
      expect(validateExplainDemo(l.demo!), isEmpty, reason: l.lessonId);
    }
  });
  test('坏数据不抛错', () {
    expect(parseExplainScripts('not json'), isEmpty);
    expect(parseExplainScripts('{"lessons":[{"lessonId":"x"}]}'), isEmpty);
  });
  for (final w in [390.0, 1280.0]) {
    testWidgets('第一屏显示文字讲解（宽 $w）', (t) async {
      t.view.physicalSize = Size(w, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: LearnLessonPage(
            title: 't',
            lesson: parseLearnChapter(_raw).first,
            texts: texts,
            explain: scripts['ch01-l1'],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('learn-explain')), findsOneWidget);
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
      expect(find.text('是什么'), findsOneWidget);
      // 版心（S-65-a）：1280 宽居中放大；讲解在舞台右半（与小图、演示并排同屏），不再占满整行；390 不启用。
      if (w > 800) {
        expect(find.byKey(const Key('lx-content-frame')), findsOneWidget);
        expect(
          t.getSize(find.byKey(const Key('learn-explain'))).width,
          greaterThan(300),
        );
      } else {
        expect(find.byKey(const Key('lx-content-frame')), findsNothing);
      }
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('learn-explain')), findsNothing);
    });
  }
}
