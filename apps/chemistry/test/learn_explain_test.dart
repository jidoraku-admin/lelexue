import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/learn/explain_data.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// C-IN-37：「学」页接入共通讲解播放器；缺片时文字兜底；宽屏居中限宽。
const _explain = 'assets/rj/g9a/learn/explain_scripts.json';
const _unit2 = 'assets/rj/g9a/learn/unit02.json';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('真实讲解数据转成共通格式，28 课、成片未出无可播放片', () async {
    final raw = File(_explain).readAsStringSync();
    final lib = parseExplainScripts(raw, chemistryCatalog.shortId);
    expect(lib.length, 28);
    expect(lib['u02.l1']!.script.what, isNotEmpty);
    expect(lib.values.every((l) => l.playableClip == null), isTrue);
  });

  testWidgets('学页第一屏显示讲解（文字兜底），第二屏不显示，1280 宽居中', (tester) async {
    final lesson = parseLearnUnit(File(_unit2).readAsStringSync())['u02.l1']!;
    final explain = parseExplainScripts(
      File(_explain).readAsStringSync(),
      chemistryCatalog.shortId,
    )['u02.l1'];
    final progress = LearnProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-ex'),
    );
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: LearnPage(
          lesson: lesson,
          title: '课',
          progress: progress,
          explain: explain,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    // 讲解卡默认展开（产品规则）；点「收起讲解」条才折起来。
    expect(find.byKey(const Key('learn-explain')), findsOneWidget);
    expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    final box = tester.getRect(find.byKey(const Key('learn-explain')));
    expect(box.left, greaterThan(50));
    expect(box.width, lessThanOrEqualTo(1200));
    // 点开关可以收起，再点又展开。
    await tester.tap(find.byKey(const Key('learn-explain-toggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('learn-explain')), findsNothing);
    await tester.tap(find.byKey(const Key('learn-explain-toggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('learn-explain')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('learn-explain')), findsNothing);
  });

  testWidgets('无讲解数据不报错', (tester) async {
    final lesson = parseLearnUnit(File(_unit2).readAsStringSync())['u02.l1']!;
    final progress = LearnProgress(
      storage: InMemoryProgressStorage(),
      userId: UserId('u-ex2'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LearnPage(lesson: lesson, title: '课', progress: progress),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('learn-explain')), findsNothing);
  });
}
