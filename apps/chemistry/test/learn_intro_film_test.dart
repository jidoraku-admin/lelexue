import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/explain_data.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// 绪论片（u00）作为 u01.l1 第一屏的「选看」入口：清单里有才显示，不挡课；只挂在 u01.l1。
const _manifest = 'assets/rj/g9a/learn/film_manifest.json';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.text);
  final String text;
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      key.endsWith('film_manifest.json')
      ? text
      : rootBundle.loadString(key, cache: cache);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('清单里的绪论片与 docs 清单 unitFilms[u00] 是同一部片', () {
    final f = parseIntroFilm(File(_manifest).readAsStringSync())!;
    final doc = jsonDecode(
      File('../../docs/data/chemistry-film-manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final u0 =
        (doc['unitFilms'] as List).cast<Map<String, dynamic>>().firstWhere(
              (e) => e['unit'] == 'u00',
            )['film']
            as Map<String, dynamic>;
    expect(f.url, u0['fileName']);
    expect(f.id, u0['workId']);
    expect(f.version, u0['version']);
    expect(parseIntroFilm(null), isNull);
    expect(parseIntroFilm('{}'), isNull);
  });

  Future<void> pumpLesson(
    WidgetTester tester,
    String shortId,
    String raw,
  ) async {
    final unit = shortId.substring(0, 3);
    final lesson = parseLearnUnit(
      File('assets/rj/g9a/learn/unit0${unit.substring(2)}.json')
          .readAsStringSync(),
    )[shortId]!;
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _Bundle(raw),
        child: MaterialApp(
          home: LearnPage(
            lesson: lesson,
            title: '课',
            progress: LearnProgress(
              storage: InMemoryProgressStorage(),
              userId: UserId('u-intro'),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('u01.l1 第一屏有选看入口，下一屏没有', (tester) async {
    await pumpLesson(tester, 'u01.l1', File(_manifest).readAsStringSync());
    expect(find.byKey(const Key('learn-intro-film')), findsOneWidget);
    expect(find.textContaining('选看：绪论片'), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('learn-intro-film')), findsNothing);
  });

  testWidgets('清单没有绪论片时不显示入口；其他课不显示', (tester) async {
    await pumpLesson(tester, 'u01.l1', '{"lessons":[]}');
    expect(find.byKey(const Key('learn-intro-film')), findsNothing);
    await pumpLesson(tester, 'u01.l2', File(_manifest).readAsStringSync());
    expect(find.byKey(const Key('learn-intro-film')), findsNothing);
  });
}
