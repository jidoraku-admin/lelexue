import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-15：练习一组的节奏（答对自动进、答错本组末尾再来一次、连击与小结）。
const _level = ChoiceLevel(
  id: 'ch01-test',
  title: '测试关',
  correctFeedback: '对',
  wrongFeedback: '再想想',
  questions: [
    ChoiceQuestion('题一', options: ['错', '对'], correctIndex: 1),
    ChoiceQuestion('题二', options: ['对', '错'], correctIndex: 0),
  ],
);

Widget _app({bool learn = true}) => MaterialApp(
  home: ChoiceLevelPage(level: _level, onGoLearn: learn ? (_) {} : null),
);

void main() {
  testWidgets('答对自动进下一题；答错本组末尾再来一次；小结给「本次学会了」', (t) async {
    await t.pumpWidget(_app());
    // 题一答错：不自动进，需点下一题；末尾追加一次。
    await t.tap(find.byKey(const Key('choice-option-0')));
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(find.text('第 1 / 2 题'), findsOneWidget);
    await t.tap(find.text('下一题'));
    await t.pump();
    // 题二答对：自动进。
    await t.tap(find.byKey(const Key('choice-option-0')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('再来一次 1 / 1'), findsOneWidget);
    // 再来一次答对。
    await t.tap(find.byKey(const Key('choice-option-1')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('本关结束：答对 1 / 2'), findsOneWidget);
    expect(find.textContaining('本次学会了：2 / 2'), findsOneWidget);
  });

  testWidgets('非先学后练模式：保持原行为（答对仍点下一题）', (t) async {
    await t.pumpWidget(_app(learn: false));
    await t.tap(find.byKey(const Key('choice-option-1')));
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(find.text('第 1 / 2 题'), findsOneWidget);
    expect(find.text('下一题'), findsOneWidget);
  });
}
