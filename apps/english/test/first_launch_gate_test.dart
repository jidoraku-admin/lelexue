import 'package:lelexue_english/data/first_launch_store.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/ui/diagnostic_page.dart';
import 'package:lelexue_english/ui/first_experience_flow.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _q = [
  ChooseQuestion(
    id: 'q1',
    stem: 'cat',
    options: ['猫', '狗'],
    answerIndex: 0,
    explanation: '',
  ),
];

void main() {
  testWidgets('首次启动进入首次体验流程', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(home: UnitListPage(loadFirstQuestions: () async => _q)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(FirstExperienceFlow), findsOneWidget);
  });

  testWidgets('已完成后不再进入', (tester) async {
    SharedPreferences.setMockInitialValues({FirstLaunchStore.key: true});
    await tester.pumpWidget(
      MaterialApp(home: UnitListPage(loadFirstQuestions: () async => _q)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(FirstExperienceFlow), findsNothing);
  });

  testWidgets('开场结束后不再自动弹入门小测；单元列表顶部有可选的小卡', (tester) async {
    SharedPreferences.setMockInitialValues({FirstLaunchStore.key: true});
    await tester.pumpWidget(
      MaterialApp(home: UnitListPage(loadFirstQuestions: () async => _q)),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DiagnosticPage), findsNothing);
    expect(find.byKey(const ValueKey('diagnostic-card')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('diagnostic-dismiss')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('diagnostic-card')), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(FirstLaunchStore.diagnosticKey), isTrue);
  });
}
