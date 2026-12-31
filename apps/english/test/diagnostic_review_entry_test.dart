import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/main.dart';
import 'package:lelexue_english/ui/diagnostic_page.dart';
import 'package:lelexue_english/ui/diagnostic_report_page.dart';
import 'package:lelexue_english/ui/review_hub_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared/widgets/widgets.dart';

final _qs = [
  for (var i = 0; i < 4; i++)
    ChooseQuestion(
      id: 'q$i',
      stem: 'word$i',
      options: ['对', '错'],
      answerIndex: 0,
      explanation: '',
    ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  testWidgets('诊断页答完题后显示报告页', (tester) async {
    await tester.pumpWidget(MaterialApp(home: DiagnosticPage(questions: _qs)));
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(const Key('diagnostic-stem')), findsOneWidget);
      await tester.tap(find.byKey(const Key('diagnostic-option-0')));
      await tester.pumpAndSettle();
    }
    expect(find.byType(DiagnosticReportPageView), findsOneWidget);
    expect(find.byKey(const Key('report-where')), findsOneWidget);
    expect(find.byKey(const Key('report-early')), findsNothing);
  });

  testWidgets('诊断页中途停下：报告提示仅供参考', (tester) async {
    await tester.pumpWidget(MaterialApp(home: DiagnosticPage(questions: _qs)));
    await tester.tap(find.byKey(const Key('diagnostic-stop')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-early')), findsOneWidget);
  });

  testWidgets('从 main.dart 进 Unit 1 地图可打开复习入口页', (tester) async {
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
    await tester.pumpWidget(const LelexueEnglishApp());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Unit 1 Making friends'));
    await tester.pump();
    await tester.tap(find.text('Unit 1 Making friends'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey<String>('unit-menu')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('unit-menu-review-hub')),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(ReviewHubPage), findsOneWidget);
    expect(find.byKey(const Key('review-card')), findsOneWidget);
    // 新档案没有错题、没有补救清单：补测与弱点关按钮不可点。
    final retest = tester.widget<LxButton>(
      find.byKey(const Key('open-retest')),
    );
    expect(retest.onPressed, isNull);
  });
}
