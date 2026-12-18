import 'support/lamp_texts_fixture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-10：做完一关回调一次，入口据此记录该课已通过步骤。
void main() {
  testWidgets('答完全部题目后触发 onFinished 一次', (t) async {
    final level = const ChoiceLevelLoader().parseLevel(
      '{"id":"t","type":"choice","title":"测试关",'
      '"texts":{"progress":"第 {n} / {total} 题","next":"下一题",'
      '"summary":"本关结束：答对 {correct} / {total}",'
      '"goLearn":"先去学","story":"看回声故事","backToLearn":"回到学习","hint":"想",'
      '"learnedAll":"全对","learnedRequeued":"{n} 道","streak":"{n} 连对"},'
      '"feedback":{"correct":"对","wrong":"再想想"},'
      '"questions":[{"prompt":"题","options":["甲","乙"],"answer":1}]}',
    );
    var n = 0;
    await t.pumpWidget(
      MaterialApp(
        home: ChoiceLevelPage(lampTexts: testLampTexts, level: level, onFinished: () => n++),
      ),
    );
    await t.tap(find.text('乙'));
    await t.pump();
    expect(n, 0);
    await t.tap(find.text('下一题'));
    await t.pump();
    expect(n, 1);
  });
}
