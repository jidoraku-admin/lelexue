import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/unlock_all.dart';
import 'package:lelexue_english/ui/first_experience_flow.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// S-45-z（2026-12-15 总监决定）：全部解锁开关打开时，新账号不强制开场与首个据点，
// 直接进单元目录；开场可从右上角「开场」按钮进入。
// 只在 `flutter test --dart-define=LELEXUE_UNLOCK_ALL=true` 下运行。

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
  testWidgets('全部解锁：新账号直接进单元目录，开场按钮可选进入', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(home: UnitListPage(loadFirstQuestions: () async => _q)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(FirstExperienceFlow), findsNothing);
    await tester.tap(find.byKey(const Key('me-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('openFirstExperience')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(FirstExperienceFlow), findsOneWidget);
  }, skip: !englishUnlockAll);
}
