import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/learn/lesson_stage.dart' show parseLessonId;
import 'package:lelexue_math/units/film_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/widgets/widgets.dart' show SceneAssets;

/// MA-113：学习页读成片清单；已定稿用播放组件，待片退回文字兜底；换版本只改数据。
void main() {
  final explain = ExplainManifest.tryFromJson(
    jsonDecode(File('assets/pep/g3a/learn/explain_manifest.json').readAsStringSync()),
  )!;
  final docs = parseFilmExplainEntries(
    jsonDecode(File('../../docs/data/math-film-manifest.json').readAsStringSync()),
  );
  final app = parseFilmExplainEntries(
    jsonDecode(File(mathFilmManifestPath).readAsStringSync()),
  );

  test('应用内清单与 docs 登记清单的讲解片条目一致', () {
    expect(app, docs);
    expect(app.length, explain.lessons.length);
  });

  test('已定稿条目换成可播放片；待片原样返回；只改数据不改代码', () {
    final l = explain.lessons.first;
    expect(applyFilmEntry(l, const {'status': '待片'}).playableClip, isNull);
    final done = {
      'workId': 'w',
      'status': '已定稿',
      'version': 2,
      'file': 'u01-l01-v2.mp4',
      'subtitle': 'u01-l01-v2.vtt',
    };
    final p = applyFilmEntry(l, done).playableClip;
    expect(p, isNotNull);
    expect(p!.videoPath, 'u01-l01-v2.mp4');
    expect(p.reviewedBy, '自查定稿，未经真人签字');
    expect(p.reviewedBy, mathSelfCheckMark);
    expect(applyFilmEntry(l, null), same(l));
  });

  test('清单里的起止秒数带给片段；没填就从头放（决定 0095）', () {
    final l = explain.lessons.first;
    final e = docs[l.lessonId]!;
    final p = applyFilmEntry(l, e).playableClip!;
    expect(p.start, ExplainClip.secToDuration(e['startSec']));
    expect(p.end, ExplainClip.secToDuration(e['endSec']));
    expect(p.hasRange, e['endSec'] != null);
    final whole = applyFilmEntry(l, {...e}..remove('startSec')..remove('endSec')).playableClip!;
    expect(whole.hasRange, isFalse);
  });

  // 随机三课（固定种子）：点开学页能看到讲解入口，待片课出兜底文字。
  // 有情景舞台图的课第一屏走「同屏版」，没有可播片段时不放讲解入口（学页设计），这里只测没有舞台图的课。
  final picks = [
    for (final l in explain.lessons)
      if (parseLessonId(l.lessonId) case final p?
          when SceneAssets.lessonPath('math', p.$1, p.$2) == null)
        l,
  ]..shuffle();
  for (final l in picks.take(3)) {
    testWidgets('${l.lessonId} 学页出讲解入口，待片出文字兜底', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: LearnPage(
            title: '学',
            lesson: LearnLesson(l.lessonId, const [
              LearnScreen(type: 'scene', text: '情境'),
            ]),
            onLearned: () {},
            explain: applyFilmEntry(l, docs[l.lessonId]),
          ),
        ),
      );
      expect(find.byKey(const Key('learn-explain')), findsOneWidget);
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    });
  }
}
