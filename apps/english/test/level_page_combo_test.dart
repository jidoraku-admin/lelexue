import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 连击与暴击接入关卡页（EN-T-213，WBS 15.2）：只影响提示文字，不影响判分。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  Level level(Stage stage) => Level(
    id: 'l1',
    stage: stage,
    title: '测试关',
    passRate: 0.8,
    questions: [
      for (var i = 1; i <= 3; i++)
        Question(
          id: 'q$i',
          prompt: '题 $i',
          options: const ['对', '错'],
          answer: 0,
          explanation: '第一项',
        ),
    ],
  );

  Future<void> pump(WidgetTester t, Level l) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: l,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    );
  }

  Future<void> choose(WidgetTester t, int i) async {
    await t.tap(find.byKey(ValueKey('option-$i')));
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> next(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump(const Duration(milliseconds: 300));
  }

  testWidgets('连续答对第 2 题起显示连击，非迁移关不暴击', (t) async {
    await pump(t, level(Stage.sentence));
    await choose(t, 0);
    expect(find.byKey(const ValueKey('combo-banner')), findsNothing);
    await next(t);
    await choose(t, 0);
    expect(find.text('2 连击！'), findsOneWidget);
    expect(find.textContaining('暴击'), findsNothing);
  });

  testWidgets('运用关答对触发暴击，结算提示用上了新的知识', (t) async {
    await pump(t, level(Stage.use));
    await choose(t, 0);
    expect(find.textContaining('暴击！'), findsOneWidget);
    await next(t);
    await choose(t, 0);
    await next(t);
    await choose(t, 0);
    await next(t);
    expect(find.byKey(const ValueKey('knowledge-used')), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('答错连击中断，且不显示暴击', (t) async {
    await pump(t, level(Stage.use));
    await choose(t, 1);
    expect(find.byKey(const ValueKey('combo-banner')), findsNothing);
    await t.pump(const Duration(seconds: 2));
  });
}
