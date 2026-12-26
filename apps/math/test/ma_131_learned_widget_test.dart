// MA-131：数学一页的组件测试与 390 / 1280 golden（点到底直达数学入口）。
// 更新基准：flutter test --update-goldens test/ma_131_learned_widget_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learned_overview.dart';
import 'package:shared/core/core.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/widgets/learned_overview_card.dart';

Widget _app(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
          body: SingleChildScrollView(
              padding: const EdgeInsets.all(16), child: child)),
    );

const _k1 = 'math.g3.v1.u01.k001';
const _k2 = 'math.g3.v1.u01.k002';
const _k3 = 'math.g3.v1.u01.k003';

SubjectLearned _partial() => buildMathLearned(
      awarded: <String>{'$_k1|2', '$_k2|1', '$_k3|1'},
      names: <String, String>{
        _k1: '秒的认识',
        _k2: '时间的计算',
        _k3: '分数的初步认识',
      },
    );

void main() {
  testWidgets('空进度、部分进度、全部学会文案，点到底直达数学入口', (tester) async {
    final empty = buildMathLearned(
        awarded: <String>{}, names: <String, String>{'a': 'A'});
    final all = buildMathLearned(
        awarded: <String>{'a|2'}, names: <String, String>{'a': 'A'});
    final log = <(SubjectCode, ReplayItem)>[];
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(LearnedOverviewCard(subjects: [empty])));
    expect(find.text('玩几课就会出现在这里'), findsOneWidget);
    await tester.pumpWidget(_app(LearnedOverviewCard(subjects: [all])));
    expect(find.text('全都学会啦，真棒！'), findsOneWidget);

    await tester.pumpWidget(_app(LearnedOverviewCard(
        subjects: [_partial()], onOpen: (s, i) => log.add((s, i)))));
    expect(find.text('学会了 1 个'), findsOneWidget);
    expect(find.text('再玩一次更牢 2 个'), findsOneWidget);
    expect(find.textContaining('薄弱'), findsNothing);
    expect(find.textContaining('排名'), findsNothing);
    final item = _partial().replay.first;
    await tester.tap(find.byKey(Key('replay-${item.id}')));
    expect(log.single.$1, SubjectCode.math);
    expect(log.single.$2.lessonRoute, mathLessonRoute);
  });

  for (final w in [390, 1280]) {
    testWidgets('golden 数学学会了 $w', (tester) async {
      await tester.binding.setSurfaceSize(Size(w.toDouble(), 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
          _app(LearnedOverviewCard(subjects: [_partial()], onOpen: (s, i) {})));
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/ma131_learned_$w.png'));
    });
  }
}
