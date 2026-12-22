import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/units/exam_hall.dart';

ExamSpec _spec() => parseExamSpecs(
  File('assets/pep/g3a/data/math-g3-exam-specs.json').readAsStringSync(),
).first;

Widget _app({
  required bool allRight,
  MasteryTracker? tracker,
  List<String>? passed,
}) => MaterialApp(
  home: ExamHallPage(
    spec: _spec(),
    seed: 5,
    tracker: tracker,
    onPassed: (e, u) => passed?.add('$e:$u'),
    questionBuilder: (c, q, done) => ElevatedButton(
      key: const Key('answer'),
      onPressed: () => done(allRight),
      child: Text('答 ${q.knowledgePoint}'),
    ),
  ),
);

void main() {
  testWidgets('全对：通过，上报 math.exam.passed，并记入掌握', (t) async {
    final tr = MasteryTracker();
    final passed = <String>[];
    await t.pumpWidget(_app(allRight: true, tracker: tr, passed: passed));
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const Key('answer')));
      await t.pump();
      final next = find.byType(FilledButton);
      if (next.evaluate().isNotEmpty) await t.tap(next.first);
      await t.pump();
    }
    expect(passed, ['$examPassedEventName:math.g3.v1.u01']);
    expect(tr.attemptsOf(_spec().picks.first.knowledgePoint), 1);
  });

  testWidgets('全错：不上报通过', (t) async {
    final passed = <String>[];
    await t.pumpWidget(_app(allRight: false, passed: passed));
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const Key('answer')));
      await t.pump();
      final next = find.byType(FilledButton);
      if (next.evaluate().isNotEmpty) await t.tap(next.first);
      await t.pump();
    }
    expect(passed, isEmpty);
    expect(find.text('重来一次'), findsOneWidget);
    expect(find.text('已得到的都还在，不扣任何东西。'), findsOneWidget);
    await t.tap(find.text('重来一次'));
    await t.pump();
    expect(find.byKey(const Key('answer')), findsOneWidget);
  });
}
