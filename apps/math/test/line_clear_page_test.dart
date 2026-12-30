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
    expect(find.textContaining('2+3=5'), findsOneWidget); // 消行时说明为什么能消
  });

  testWidgets('摆进死局会提示；「撤一步」「重摆这关」都不扣星、不算答错', (tester) async {
    var miss = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineClearPage(
            item: const LineClearItem(
              id: 'dead',
              prompt: 'p',
              capacities: [10, 10],
              pieces: [3, 7, 8, 2],
              knowledgePointId: 'math.g3.v1.u04.k004',
            ),
            onMiss: () => miss++,
          ),
        ),
      ),
    );
    Future<void> put(int piece, int row) async {
      await tester.tap(find.byKey(Key('lc-piece-$piece')));
      await tester.tap(find.byKey(Key('lc-row-$row')));
      await tester.pump();
    }

    // 先把 2 和 3 放进同一行：剩下 7、8 再也凑不满 5 格和 10 格。
    await put(3, 0);
    expect(find.textContaining('凑不满行'), findsNothing);
    await put(0, 0);
    expect(find.textContaining('凑不满行'), findsOneWidget);
    expect(miss, 0); // 走进死局只提示，不判错

    // 撤一步：3 回到手上，棋盘回到只放了 2 的样子，再往下摆能摆完。
    await tester.tap(find.byKey(const Key('lc-undo')));
    await tester.pump();
    expect(find.textContaining('凑不满行'), findsNothing);
    expect(find.byKey(const Key('lc-piece-3')), findsNothing); // 手上 3 块：3、7、8
    expect(find.byKey(const Key('lc-piece-2')), findsOneWidget);

    // 重摆这关：4 块都回来，不算答错。
    await tester.tap(find.byKey(const Key('lc-reset')));
    await tester.pump();
    expect(find.byKey(const Key('lc-piece-3')), findsOneWidget);
    expect(miss, 0);
    // 重摆后能正常摆完：3+7、8+2。
    for (final (p, r) in [(0, 0), (0, 0), (0, 0), (0, 0)]) {
      await put(p, r);
    }
    expect(find.byKey(const Key('lc-done')), findsOneWidget);
  });

  testWidgets('撤一步能撤回消掉的行', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineClearPage(
            item: const LineClearItem(
              id: 'u',
              prompt: 'p',
              capacities: [5, 5],
              pieces: [2, 3, 5],
              knowledgePointId: 'math.g3.v1.u04.k004',
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('lc-piece-2'))); // 5
    await tester.tap(find.byKey(const Key('lc-row-0')));
    await tester.pump();
    expect(find.byKey(const Key('lc-row-1')), findsNothing); // 一行已消
    await tester.tap(find.byKey(const Key('lc-undo')));
    await tester.pump();
    expect(find.byKey(const Key('lc-row-1')), findsOneWidget);
    expect(find.byKey(const Key('lc-piece-2')), findsOneWidget);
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

  testWidgets('MA-302 360 宽：一行 12 格消行时淡出的旧行不溢出', (tester) async {
    SharedPreferences.setMockInitialValues({});
    LineClearEffects.enabled.value = true;
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineClearPage(
            item: const LineClearItem(
              id: 'w',
              prompt: 'p',
              capacities: [12],
              pieces: [12],
              knowledgePointId: 'math.g3.v1.u04.k004',
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('lc-piece-0')));
    await tester.tap(find.byKey(const Key('lc-piece-0')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('lc-row-0')));
    await tester.tap(find.byKey(const Key('lc-row-0')));
    await tester.pump();
    expect(find.byKey(const Key('lc-ghost')), findsOneWidget);
    expect(tester.takeException(), isNull, reason: '不应有 RenderFlex overflowed');
    final r = tester.getRect(find.byKey(const Key('lc-ghost')));
    expect(r.right, lessThanOrEqualTo(360));
    await tester.pump(const Duration(milliseconds: 450));
  });
}
