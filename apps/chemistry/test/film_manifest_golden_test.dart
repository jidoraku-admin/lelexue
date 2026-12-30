import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/learn/explain_data.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:lelexue_chemistry/slices/unit_story_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/explain/explain.dart';
import 'package:shared/progress/progress_store.dart';

// C-IN-89 golden（0094）：待片课退回文字讲解兜底的整页图。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest = jsonDecode(
    File('../../docs/data/chemistry-film-manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final entries = (manifest['lessons'] as List).cast<Map<String, dynamic>>();
  final lib = parseExplainScripts(
    File('assets/rj/g9a/learn/explain_scripts.json').readAsStringSync(),
    chemistryCatalog.shortId,
  );

  tearDown(() => chemistryStoryFilmBackendOverride = null);

  Future<void> open(
    WidgetTester tester,
    String id,
    ExplainLesson explain,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final short = chemistryCatalog.shortId(id);
    final unit = short.substring(0, 3).replaceFirst('u', 'unit');
    final lesson = parseLearnUnit(
      File('assets/rj/g9a/learn/$unit.json').readAsStringSync(),
    )[short]!;
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          child: LearnPage(
            lesson: lesson,
            title: '课',
            progress: LearnProgress(
              storage: InMemoryProgressStorage(),
              userId: UserId('u-film'),
            ),
            explain: explain,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('learn-explain-toggle')));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('C-IN-89 golden：待片课学习页出文字讲解兜底', (tester) async {
    // 讲解库这里不读清单（不出片），取第一课出兜底整页图；12-26 起清单各课已定稿，不再按状态挑。
    final e = entries.first;
    final id = e['lessonId'] as String;
    await open(tester, id, lib[chemistryCatalog.shortId(id)]!);
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('goldens/film_manifest_fallback.png'),
    );
  });
}
