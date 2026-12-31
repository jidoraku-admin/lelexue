import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/units/film_manifest.dart';
import 'package:material_ui/material_ui.dart';

/// 图文审计：第 7 单元第 5 课的「比赛场次」片（clip-03）要有入口；讲解页标题带课名。
void main() {
  const lessonId = 'math.g3.v1.u07.l05';
  final docs = jsonDecode(
    File('../../docs/data/math-film-manifest.json').readAsStringSync(),
  );
  final app = jsonDecode(File(mathFilmManifestPath).readAsStringSync());

  test('比赛场次片登记在本课 extraFilms，应用内清单与 docs 一致，文件与 unitFilms 里那部相同', () {
    final d = parseFilmExtraEntries(docs)[lessonId]!;
    final a = parseFilmExtraEntries(app)[lessonId]!;
    expect(a, d);
    expect(d, hasLength(1));
    expect(d.first['title'], '比赛场次');
    expect(d.first['status'], '已定稿');
    final unit7 = (docs['units'] as List).firstWhere((u) => u['unitNo'] == 7);
    final unitFilm = (unit7['unitFilms'] as List).first['film'] as Map;
    expect(d.first['file'], unitFilm['file']);
    expect(d.first['subtitle'], unitFilm['subtitle']);
    expect(applyFilmEntryForTest(d.first), isNotNull);
  });

  test('讲解页标题带课名：「讲解：课名」，不再只是第N单元第M课', () {
    final explain = jsonDecode(
      File('assets/pep/g3a/learn/explain_manifest.json').readAsStringSync(),
    );
    final cat = jsonDecode(
      File('assets/pep/g3a/catalog.json').readAsStringSync(),
    );
    final names = {
      for (final u in cat['units'] as List)
        for (final l in u['lessons'] as List)
          'math.g3.v1.u0${u['no']}.l0${l['no']}': l['title'] as String,
    };
    final lessons = explain['lessons'] as List;
    expect(lessons, hasLength(40));
    for (final l in lessons) {
      expect(l['title'], '讲解：${names[l['lessonId']]}', reason: l['lessonId']);
    }
  });

  testWidgets('第 7 单元第 5 课学页：讲解区有「第一部 / 第二部：比赛场次」两个入口，点第二部换成 clip-03', (
    t,
  ) async {
    t.view.physicalSize = const Size(1000, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '搭配',
          lesson: LearnLesson(lessonId, const [
            LearnScreen(type: 'concept', text: '概念'),
          ]),
          onLearned: () {},
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('learn-film-tab-0')), findsOneWidget);
    expect(find.text('第二部：比赛场次'), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-film-tab-1')));
    await t.pump();
    expect(find.byKey(const Key('learn-explain')), findsOneWidget);
  });

  testWidgets('别的课没有切换条', (t) async {
    t.view.physicalSize = const Size(1000, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: LearnLesson('math.g3.v1.u07.l04', const [
            LearnScreen(type: 'concept', text: '概念'),
          ]),
          onLearned: () {},
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('learn-film-tab-0')), findsNothing);
  });
}

Object? applyFilmEntryForTest(Map<String, dynamic> e) =>
    e['file'] is String && (e['file'] as String).endsWith('.mp4') ? e : null;
