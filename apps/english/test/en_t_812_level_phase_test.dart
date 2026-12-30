import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v25 第三轮：认词关页头亮「练」；Boss、复习关、补救关是「闯」，页头要亮「闯」。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  Level level(String id, Stage stage) => Level(
    id: id,
    stage: stage,
    title: '测试关',
    passRate: 0.8,
    questions: [
      for (var i = 1; i <= 3; i++)
        Question(
          id: '$id-q$i',
          prompt: '题 $i',
          options: const ['对', '错'],
          answer: 0,
          explanation: '第一项',
        ),
    ],
  );

  Future<String> highlighted(WidgetTester t, Level l) async {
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
    await t.pump();
    final strip = find.bySemanticsLabel(RegExp(r'第 \d 步，共 3 步：.*当前'));
    expect(strip, findsOneWidget);
    final label = t.getSemantics(strip).label;
    return label.split('：')[1].split('，')[0];
  }

  testWidgets('认词关亮「练」', (t) async {
    expect(await highlighted(t, level('w', Stage.word)), '练');
  });
  testWidgets('单元 Boss 亮「闯」', (t) async {
    expect(await highlighted(t, level('b', Stage.boss)), '闯');
  });
  testWidgets('复习关亮「闯」', (t) async {
    expect(await highlighted(t, level('r', Stage.review)), '闯');
  });
}
