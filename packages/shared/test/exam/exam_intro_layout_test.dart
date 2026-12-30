import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/exam.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/review_kit.dart';
import 'package:shared/widgets/ui_kit.dart';

const _spec = ExamSpec(
  editionId: 't',
  volume: 'a',
  midtermUnitIds: ['u02'],
  units: [
    ExamUnit(unitId: 'u02', title: '二', points: [
      ExamKnowledgePoint(kpId: 'k1', name: '混合运算', lessonId: 'l1'),
    ]),
  ],
  defaults: ExamDefaults(unitCount: 4),
);

Widget _app(Widget home) => MaterialApp(theme: UiTokens.theme(), home: home);

Future<void> _size(WidgetTester t, Size s) async {
  await t.binding.setSurfaceSize(s);
  addTearDown(() => t.binding.setSurfaceSize(null));
}

void main() {
  for (final size in const [Size(360, 640), Size(1280, 800), Size(1905, 840)]) {
    testWidgets('考试入口卡 ${size.width.toInt()}：带小图、状态、一个开始按钮，不溢出', (t) async {
      await _size(t, size);
      var started = 0;
      await t.pumpWidget(_app(Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            for (final st in ExamEntryState.values)
              ExamEntryCard(
                subject: 'math',
                unitIndex: 2,
                title: '第二单元 混合运算 单元测试',
                state: st,
                score: 92,
                remainingLessons: 3,
                onStart: () => started++,
              ),
          ]),
        ),
      )));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('未开放 · 还有 3 课没学完'), findsOneWidget);
      expect(find.text('可考'), findsOneWidget);
      expect(find.text('已考 92 分'), findsOneWidget);
      expect(find.byKey(const Key('exam-entry-start')), findsNWidgets(3));
      expect(t.getSize(find.byKey(const Key('exam-entry-start')).first).height, greaterThanOrEqualTo(44));
      await t.tap(find.byKey(const Key('exam-entry-start')).first);
      expect(started, 1);
    });
  }

  for (final size in const [Size(360, 640), Size(1280, 800), Size(1905, 840)]) {
    testWidgets('考试入口页 ${size.width.toInt()}×${size.height.toInt()}：不溢出、一个主按钮、左上返回', (t) async {
      await _size(t, size);
      var back = 0;
      await t.pumpWidget(_app(ExamIntroPage(
        subject: 'math',
        scope: ExamScope.unit('u02'),
        title: '第二单元 混合运算',
        spec: _spec,
        readiness: const ExamReadiness(ready: true, remainingLessons: 0),
        onStart: () {},
        onBack: () => back++,
      )));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('exam-banner')), findsOneWidget);
      expect(find.byKey(const Key('exam-start')), findsOneWidget);
      expect(find.text('可考'), findsOneWidget);
      // 点击热区 ≥44
      expect(t.getSize(find.byKey(const Key('exam-back'))).shortestSide, greaterThanOrEqualTo(44));
      expect(t.getSize(find.byKey(const Key('exam-start'))).height, greaterThanOrEqualTo(44));
      // 返回箭头在左上
      expect(t.getTopLeft(find.byKey(const Key('exam-back'))).dy, lessThan(60));
      await t.tap(find.byKey(const Key('exam-back')));
      expect(back, 1);
    });
  }

  testWidgets('入口状态：未开放 / 可考 / 已考 分数', (t) async {
    await _size(t, const Size(360, 640));
    expect(examEntryStateLabel(ExamEntryState.locked, remainingLessons: 3), '未开放 · 还有 3 课没学完');
    expect(examEntryStateLabel(ExamEntryState.ready), '可考');
    expect(examEntryStateLabel(ExamEntryState.taken, score: 88), '已考 88 分');
    await t.pumpWidget(_app(ExamIntroPage(
      scope: ExamScope.midterm(),
      title: '期中',
      spec: _spec,
      readiness: const ExamReadiness(ready: false, remainingLessons: 2),
      lastAttempt: const ExamAttempt(seed: 1, takenAt: 'x', score: 88, questionIds: [], kp: {}),
      onStart: () {},
    )));
    expect(find.text('已考 88 分'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    testWidgets('复习条与课页壳（不显示学练闯）${size.width.toInt()}', (t) async {
      await _size(t, size);
      await t.pumpWidget(_app(LessonScaffold(
        subject: 'physics',
        title: '复习',
        showPhases: false,
        backArrow: true,
        onClose: () {},
        body: const Column(children: [
          ReviewDueBar(subject: 'physics', count: 5, position: 2),
          ReviewItemCard(title: '知识点', child: Text('题干')),
        ]),
      )));
      expect(t.takeException(), isNull);
      expect(find.text('今天该复习 5 个'), findsOneWidget);
      expect(find.text('第 2 / 5 个'), findsOneWidget);
      expect(find.text('学'), findsNothing);
      expect(find.text('闯'), findsNothing);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    });
  }

  testWidgets('课页壳默认仍显示学练闯与关闭叉', (t) async {
    await _size(t, const Size(360, 640));
    await t.pumpWidget(_app(LessonScaffold(
      subject: 'math', title: '课', onClose: () {}, body: const SizedBox(),
    )));
    expect(find.text('学'), findsWidgets);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
  });
}
