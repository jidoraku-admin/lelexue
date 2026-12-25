// MA-61 R3b：天平称重练习页。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit03-measure-items.json';

List<MassItem> _all() => parseMassItems(File(_path).readAsStringSync());

// 另一课的 fixture：只换数据，同一份代码。
const _otherLesson = '''
{"groupSize":2,"items":[
{"id":"f1","itemType":"math.build","variant":"measure_mass","knowledgePoint":"math.g3.v1.u03.k008","prompt":"另一课第一题","objectName":"一盒饼干","objectG":300,"weightSteps":[100,200]},
{"id":"f2","itemType":"math.build","variant":"measure_mass","knowledgePoint":"math.g3.v1.u03.k009","prompt":"另一课第二题","objectName":"一袋糖","objectG":400,"weightSteps":[100,200]},
{"id":"f3","itemType":"math.build","variant":"measure_mass","knowledgePoint":"math.g3.v1.u03.k009","prompt":"另一课第三题","objectName":"一袋糖","objectG":400,"weightSteps":[100,200]}
]}
''';

Future<void> _pump(
  WidgetTester t,
  List<MassItem> items, {
  int groupSize = 5,
  MasteryTracker? tracker,
  VoidCallback? onBackToLearn,
}) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MassPracticePage(
          items: items,
          groupSize: groupSize,
          tracker: tracker,
          onBackToLearn: onBackToLearn,
        ),
      ),
    ),
  );
}

Future<void> _tapKey(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

String _feedbackText(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('measure-feedback'))).data!;

void main() {
  test('反馈文案：只说轻了、重了，不含物体质量', () {
    final it = _all().firstWhere((i) => i.objectG == 500);
    expect(massFeedback(it, [200]), contains('轻了'));
    expect(massFeedback(it, [200]), isNot(contains('500')));
    expect(massFeedback(it, [500, 100]), contains('重了'));
    expect(massFeedback(it, const []), contains('先放'));
    expect(massFeedback(it, [300]), contains('不能'));
    expect(massFeedback(it, [500]), contains('平衡'));
  });

  testWidgets('能进入；放对后出现「下一题」，错了只给方向', (t) async {
    final tr = MasteryTracker();
    await _pump(t, _all(), tracker: tr);
    expect(find.byKey(const Key('measure-prompt')), findsOneWidget);
    expect(find.byKey(const Key('measure-next')), findsNothing);
    await _tapKey(t, 'measure-weight-200');
    await _tapKey(t, 'measure-check');
    expect(_feedbackText(t), contains('轻了'));
    expect(find.byKey(const Key('measure-next')), findsNothing);
    await _tapKey(t, 'measure-weight-100');
    await _tapKey(t, 'measure-weight-200');
    await _tapKey(t, 'measure-check');
    expect(_feedbackText(t), contains('平衡'));
    expect(find.byKey(const Key('measure-next')), findsOneWidget);
    expect(tr.totalAttempts, 1);
    expect(tr.totalCorrect, 0, reason: '只记第一次作答');
  });

  testWidgets('点右盘砝码可拿下；清空右盘；空盘点检查不记作答', (t) async {
    final tr = MasteryTracker();
    await _pump(t, _all(), tracker: tr);
    await _tapKey(t, 'measure-check');
    expect(tr.totalAttempts, 0);
    await _tapKey(t, 'measure-weight-200');
    expect(find.byKey(const Key('measure-pan-0')), findsOneWidget);
    await _tapKey(t, 'measure-pan-0');
    expect(find.byKey(const Key('measure-pan-0')), findsNothing);
    await _tapKey(t, 'measure-weight-200');
    await _tapKey(t, 'measure-clear');
    expect(find.byKey(const Key('measure-pan-0')), findsNothing);
  });

  testWidgets('拖拽：把砝码拖进右盘', (t) async {
    await _pump(t, _all());
    final from = t.getCenter(find.byKey(const Key('measure-weight-200')));
    final to = t.getCenter(find.byKey(const Key('measure-pan')));
    final g = await t.startGesture(from);
    await g.moveTo(Offset(from.dx, from.dy - 30));
    await g.moveTo(to);
    await g.up();
    await t.pump();
    expect(find.byKey(const Key('measure-pan-0')), findsOneWidget);
  });

  testWidgets('答错时有回去看讲解的入口', (t) async {
    var back = 0;
    await _pump(t, _all(), onBackToLearn: () => back++);
    await _tapKey(t, 'measure-weight-200');
    await _tapKey(t, 'measure-check');
    await _tapKey(t, 'measure-learn');
    expect(back, 1);
  });

  testWidgets('只换数据：另一课 fixture 跑通，一组做完出休息提示', (t) async {
    final items = parseMassItems(_otherLesson);
    await _pump(t, items, groupSize: 2);
    await _tapKey(t, 'measure-weight-200');
    await _tapKey(t, 'measure-weight-100');
    await _tapKey(t, 'measure-check');
    await _tapKey(t, 'measure-next');
    expect(find.text('另一课第二题'), findsOneWidget);
    await _tapKey(t, 'measure-weight-200');
    await _tapKey(t, 'measure-weight-200');
    await _tapKey(t, 'measure-check');
    await _tapKey(t, 'measure-next');
    expect(find.byKey(const Key('measure-rest')), findsOneWidget);
    expect(find.textContaining('休息一下'), findsOneWidget);
    expect(find.text('另一课第三题'), findsNothing);
  });

  testWidgets('不累：页面树里没有倒计时、排名、连击、扣分组件', (t) async {
    await _pump(t, _all());
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    for (final w in ['排名', '倒计时', '快点', '连击', '扣分', '剩余时间']) {
      expect(find.textContaining(w), findsNothing, reason: w);
    }
  });

  testWidgets('加载器：读到数据能进入，读不到出错提示', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MassPracticeLoader(loadSource: () async => _otherLesson),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('另一课第一题'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MassPracticeLoader(
            loadSource: () => Future<String>.error(const FormatException('x')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('measure-load-error')), findsOneWidget);
  });

  testWidgets('MA-107⑤ 右盘合计随砝码数出来；平衡后写出物体质量', (t) async {
    await _pump(t, parseMassItems(_otherLesson), groupSize: 1);
    await t.tap(find.byKey(const Key('measure-weight-100')));
    await t.pump();
    expect(find.text('右盘合计：100 克'), findsOneWidget);
    expect(find.byKey(const Key('measure-balanced-mass')), findsNothing);
    await t.tap(find.byKey(const Key('measure-weight-200')));
    await t.pump();
    expect(find.text('右盘合计：300 克'), findsOneWidget);
    // 平衡了也不在按「称好了」之前写出物体质量。
    expect(find.byKey(const Key('measure-balanced-mass')), findsNothing);
    await t.tap(find.byKey(const Key('measure-check')));
    await t.pump();
    expect(find.text('平衡了：一盒饼干 = 300 克'), findsOneWidget);
  });

  testWidgets('MA-111 左盘质量未知、问句与砝码克数齐全；提示出现时按钮不动', (t) async {
    final items = _all();
    await _pump(t, items, groupSize: items.length);
    for (var n = 0; n < items.length; n++) {
      final it = items[n];
      expect(find.byKey(const Key('measure-unknown')), findsOneWidget);
      expect(find.text('问：左盘的${it.objectName}是多少？'), findsOneWidget);
      for (final g in it.weightSteps) {
        expect(find.text(massLabel(g)), findsWidgets);
      }
      await _tapKey(
        t,
        'measure-weight-${it.weightSteps.firstWhere((g) => (g - it.objectG).abs() > it.tolerance)}',
      );
      final before = t.getTopLeft(find.byKey(const Key('measure-check')));
      await _tapKey(t, 'measure-check');
      expect(find.byKey(const Key('measure-feedback')), findsOneWidget);
      expect(t.getTopLeft(find.byKey(const Key('measure-check'))), before);
      // 答案 = 右盘合计：拆成砝码放对。
      await _tapKey(t, 'measure-clear');
      var left = it.objectG;
      for (final g in [...it.weightSteps]..sort((a, b) => b.compareTo(a))) {
        while (left >= g) {
          await _tapKey(t, 'measure-weight-$g');
          left -= g;
        }
      }
      await _tapKey(t, 'measure-check');
      if (n + 1 < items.length) await _tapKey(t, 'measure-next');
    }
  });
}
