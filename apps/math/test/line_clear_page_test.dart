// MA-104 消行画面：点选放置、放不下提示、全消后记对、可解性自检。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('题目文件全部可解', () {
    final src = File('assets/pep/g3a/data/math-g3-unit06-line-clear-items.json')
        .readAsStringSync();
    expect(parseLineClearItems(src), hasLength(4));
    final ten = File('assets/pep/g3a/data/math-g3-unit04-line-clear-items.json')
        .readAsStringSync();
    final tenItems = parseLineClearItems(ten);
    expect(tenItems, hasLength(16));
    // 4-3（k004）、4-4（k005）各 8 关，约 5 分钟一组。
    for (final kp in ['k004', 'k005']) {
      expect(
        tenItems.where((i) => i.knowledgePointId.endsWith(kp)),
        hasLength(8),
        reason: kp,
      );
    }
    final rev = File('assets/pep/g3a/data/math-g3-unit07-line-clear-items.json')
        .readAsStringSync();
    expect(parseLineClearItems(rev), hasLength(4));
  });

  test('凑不满的题被拒绝', () {
    const bad =
        '{"items":[{"id":"a","itemType":"math.build","variant":"line_clear",'
        '"knowledgePoint":"math.g3.v1.u06.k006","prompt":"p","rows":[8],"pieces":[3,4]}]}';
    expect(() => parseLineClearItems(bad), throwsFormatException);
  });

  testWidgets('放不下提示多出份数，再放对后消完', (tester) async {
    var done = 0, miss = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineClearPage(
            item: const LineClearItem(
              id: 'x',
              prompt: 'p',
              capacities: [5],
              pieces: [3, 2],
              knowledgePointId: 'math.g3.v1.u06.k006',
            ),
            onDone: () => done++,
            onMiss: () => miss++,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('lc-piece-0')));
    await tester.tap(find.byKey(const Key('lc-row-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lc-piece-0')));
    await tester.tap(find.byKey(const Key('lc-row-0')));
    await tester.pump();
    expect(done, 1);
    expect(miss, 0);
    expect(find.byKey(const Key('lc-done')), findsOneWidget);
    expect(find.textContaining('3+2=5'), findsOneWidget); // 消行时说明为什么能消
  });

  testWidgets('消行时旧行淡出约 0.4 秒后移除', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineClearPage(
            item: const LineClearItem(
              id: 'z',
              prompt: 'p',
              capacities: [5],
              pieces: [5],
              knowledgePointId: 'math.g3.v1.u06.k006',
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('lc-piece-0')));
    await tester.tap(find.byKey(const Key('lc-row-0')));
    await tester.pump();
    expect(find.byKey(const Key('lc-ghost')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    expect(find.byKey(const Key('lc-ghost')), findsNothing);
  });

  testWidgets('关掉特效开关后消行不出现淡出', (tester) async {
    // 本机已存「关」：页面启动时 load() 读回，开关为关（持久化生效）。
    SharedPreferences.setMockInitialValues({
      'lx_math_line_clear_effects': false,
    });
    LineClearEffects.enabled.value = true;
    addTearDown(() => LineClearEffects.enabled.value = true);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LineClearPage(
              item: const LineClearItem(
                id: 'z',
                prompt: 'p',
                capacities: [4],
                pieces: [4],
                knowledgePointId: 'math.g3.v1.u06.k006',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(LineClearEffects.enabled.value, isFalse);
    expect(find.byKey(const Key('lc-effects-switch')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lc-piece-0')));
    await tester.tap(find.byKey(const Key('lc-row-0')));
    await tester.pump();
    expect(find.byKey(const Key('lc-ghost')), findsNothing);
  });

  testWidgets('块比空位大：提示多了几份并记一次未成功', (tester) async {
    var miss = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineClearPage(
            item: const LineClearItem(
              id: 'y',
              prompt: 'p',
              capacities: [4, 5],
              pieces: [3, 1, 5],
              knowledgePointId: 'math.g3.v1.u06.k006',
            ),
            onMiss: () => miss++,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('lc-piece-2'))); // 5 份
    await tester.tap(find.byKey(const Key('lc-row-0'))); // 只有 4 格
    await tester.pump();
    expect(miss, 1);
    expect(find.textContaining('多了 1 份'), findsOneWidget);
  });
}
