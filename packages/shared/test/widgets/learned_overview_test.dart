// S-75-a：「学会了／待加强」一页组件测试与 390 / 1280 golden。
// 更新基准：flutter test --update-goldens test/widgets/learned_overview_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/widgets/widgets.dart';

ReplayItem _r(String id, String t) =>
    ReplayItem(id: id, title: t, lessonRoute: '/lesson/$id');

List<SubjectLearned> _data() => [
      SubjectLearned(subject: SubjectCode.english, learnedCount: 0),
      SubjectLearned(subject: SubjectCode.math, learnedCount: 12, replay: [
        _r('m1', '分数加减'),
        _r('m2', '小数乘法'),
        _r('m3', '面积'),
        _r('m4', '角的度量'),
      ]),
      SubjectLearned(subject: SubjectCode.chinese, learnedCount: 30),
      SubjectLearned(
          subject: SubjectCode.physics,
          learnedCount: 5,
          replay: [_r('p1', '光的反射')]),
      SubjectLearned(subject: SubjectCode.chemistry, learnedCount: 3),
    ];

Widget _app(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: UiTokens.theme(),
      home: Scaffold(
          body: SingleChildScrollView(
              padding: const EdgeInsets.all(16), child: child)),
    );

void main() {
  test('契约校验与状态', () {
    expect(() => ReplayItem(id: '', title: 't', lessonRoute: 'r'),
        throwsArgumentError);
    expect(() => SubjectLearned(subject: SubjectCode.math, learnedCount: -1),
        throwsArgumentError);
    final d = _data();
    expect(d[0].isEmpty, isTrue);
    expect(d[2].allLearned, isTrue);
    expect(d[1].allLearned, isFalse);
    expect(d[1].replayCount, 4);
  });

  testWidgets('空进度、部分进度、全部学会文案，点到底直达课', (tester) async {
    final log = <(SubjectCode, ReplayItem)>[];
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(LearnedOverviewCard(
        subjects: _data(), onOpen: (s, i) => log.add((s, i)))));
    expect(find.text('玩几课就会出现在这里'), findsOneWidget);
    expect(find.text('学会了 12 个'), findsOneWidget);
    expect(find.text('再玩一次更牢 4 个'), findsOneWidget);
    expect(find.text('全都学会啦，真棒！'), findsNWidgets(2));
    expect(find.textContaining('薄弱'), findsNothing);
    expect(find.textContaining('排名'), findsNothing);
    expect(find.byKey(const Key('replay-m4')), findsNothing);
    await tester.tap(find.byKey(const Key('toggle-math')));
    await tester.pump();
    expect(find.byKey(const Key('replay-m4')), findsOneWidget);
    await tester.tap(find.byKey(const Key('replay-m4')));
    expect(log.single.$1, SubjectCode.math);
    expect(log.single.$2.lessonRoute, '/lesson/m4');
  });

  for (final w in [390, 1280]) {
    testWidgets('golden 学会了与待加强 $w', (tester) async {
      await tester.binding.setSurfaceSize(Size(w.toDouble(), 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
          _app(LearnedOverviewCard(subjects: _data(), onOpen: (s, i) {})));
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/learned_overview_$w.png'));
    });
  }
}
