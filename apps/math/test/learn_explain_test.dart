import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:shared/explain/explain_all.dart';

// 40 课都有自己的课图后，第一屏一律走「图下带看讲解入口」的同屏版；缺片文字兜底和版心这两条
// 验的是不带舞台图的整页滚动版，所以学习数据用一个没有课图的课号（第 9 单元），讲解清单仍用首课的。
const _noArtId = 'math.g3.v1.u09.l01';

void main() {
  final manifest = ExplainManifest.tryFromJson(
    jsonDecode(
      File('assets/pep/g3a/learn/explain_manifest.json').readAsStringSync(),
    ),
  )!;

  test('清单覆盖每课学习数据，演示数据合法', () {
    var n = 0;
    for (final f in Directory('assets/pep/g3a/learn').listSync()) {
      if (!f.path.contains('unit')) continue;
      for (final id in parseLearnUnit(File(f.path).readAsStringSync()).keys) {
        final l = manifest.lesson(id);
        expect(l, isNotNull, reason: id);
        expect(validateExplainDemo(l!.demo!), isEmpty, reason: id);
        n++;
      }
    }
    expect(n, 40);
  });

  testWidgets('学页第一屏显示讲解（缺片文字兜底）', (t) async {
    final first = manifest.lessons.first;
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: LearnLesson(_noArtId, const [
            LearnScreen(type: 'scene', text: '情境'),
            LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['a']),
          ]),
          onLearned: () {},
          explain: first,
        ),
      ),
    );
    expect(find.byKey(const Key('learn-explain')), findsOneWidget);
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
  });

  testWidgets('学页 1280 宽走共通版心（居中、最大宽 1200）', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final first = manifest.lessons.first;
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: LearnLesson(_noArtId, const [
            LearnScreen(type: 'scene', text: '情境'),
          ]),
          onLearned: () {},
          explain: first,
        ),
      ),
    );
    final w = t.getSize(find.byKey(const Key('lx-content-frame'))).width;
    expect(w, 1200);
    expect(find.byKey(const Key('learn-explain')), findsOneWidget);
  });
}
