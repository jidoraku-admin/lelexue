import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/remediation_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Question _q(String id) => Question(
  id: id,
  prompt: 'prompt $id',
  options: const ['a', 'b'],
  answer: 0,
  explanation: '',
  knowledgePointId: 'k1',
);

Unit _unit() => Unit(
  code: 'Unit 1',
  title: 'Unit 1',
  scenario: '',
  characters: const [],
  words: const [],
  knowledgePoints: const [],
  levels: [
    Level(
      id: 'l1',
      stage: Stage.word,
      title: 'l1',
      questions: [_q('w1'), _q('w2')],
      passRate: 0.8,
    ),
  ],
  validation: 'passed',
);

Future<void> _pump(WidgetTester tester, Progress progress) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<bool>(
                  builder: (_) => RemediationPage(
                    unit: _unit(),
                    progress: progress,
                    store: const ProgressStore(unitCode: 'Unit 1'),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('补救页逐题作答，完成后解除验收锁定并保存进度', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final progress = Progress()..startAcceptanceRemediation(['w1', 'w2']);
    await _pump(tester, progress);

    expect(find.text('第 1 / 2 题'), findsOneWidget);
    final next = find.byKey(const ValueKey<String>('remediation-next'));
    expect(tester.widget<LxButton>(next).onPressed, isNull);

    await tester.tap(
      find.byKey(const ValueKey<String>('remediation-option-0')),
    );
    await tester.pump();
    expect(tester.widget<LxButton>(next).onPressed, isNotNull);
    await tester.tap(next);
    await tester.pumpAndSettle();

    expect(find.text('第 2 / 2 题'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('remediation-option-1')),
    );
    await tester.pump();
    await tester.tap(next);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('remediation-done')),
      findsOneWidget,
    );
    expect(progress.remediationPending, isFalse);
    // 补一补结算：有乐乐、不给星，写补好了几个知识点，只有「返回验收」「再练一次」两个按钮。
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.textContaining('补好了'), findsWidgets);
    expect(find.text('返回验收'), findsOneWidget);
    expect(find.text('再练一次'), findsOneWidget);
    expect(find.text('回到课'), findsNothing);
    expect(find.text('下一步'), findsNothing);
    expect(find.text('这一局学到了什么'), findsOneWidget);
  });

  testWidgets('没有补救题目时显示空状态，确认后解除锁定', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final progress = Progress();
    await _pump(tester, progress);

    expect(
      find.byKey(const ValueKey<String>('remediation-empty')),
      findsOneWidget,
    );
    await tester.tap(find.text('确认完成'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('remediation-done')),
      findsOneWidget,
    );
    expect(progress.remediationPending, isFalse);
  });
}
