import 'support/lamp_texts_fixture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/chapter_progress.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-15：练习组织（答对自动进下一题、答错排到本组末尾再来一次、小结）。
const _level = ChoiceLevel(
  id: 't',
  title: '测试关',
  correctFeedback: '对',
  wrongFeedback: '再想想',
  texts: {
    'progress': '第 {n} / {total} 题',
    'next': '下一题',
    'summary': '本关结束：答对 {correct} / {total}',
    'goLearn': '先去学',
    'story': '看回声故事',
    'backToLearn': '回到学习',
    'hint': '先想：题目问的是什么量？',
    'learnedAll': '本次学会了：这一组的题都一次做对。',
    'learnedRequeued': '本次学会了：{n} 道题再做一次后掌握。',
    'streak': '最多连对 {n} 题，真棒！',
  },
  questions: [
    ChoiceQuestion('甲', options: ['a', 'b'], correctIndex: 0),
    ChoiceQuestion('乙', options: ['a', 'b'], correctIndex: 0),
  ],
);

void main() {
  testWidgets('先学后练：答对自动进下一题，答错末尾再来一次，小结有「本次学会了」', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: ChoiceLevelPage(lampTexts: testLampTexts, level: _level, onGoLearn: (_) {}),
      ),
    );
    await t.tap(find.byKey(const Key('choice-option-1'))); // 甲答错
    await t.pump();
    expect(find.byKey(const Key('practice-back-to-learn')), findsOneWidget);
    await t.tap(find.text('我知道了'));
    await t.pump();
    await t.tap(find.byKey(const Key('choice-option-0'))); // 乙答对
    await t.pump(const Duration(milliseconds: 1300));
    expect(find.textContaining('再练 1 题'), findsWidgets); // 甲排到末尾
    await t.tap(find.byKey(const Key('choice-option-0')));
    await t.pump(const Duration(milliseconds: 1300));
    expect(find.byKey(const Key('practice-learned')), findsOneWidget);
    expect(find.textContaining('一次答对 1 / 2'), findsOneWidget);
  });

  testWidgets('无学习入口时行为不变：答对不自动前进', (t) async {
    await t.pumpWidget(MaterialApp(home: ChoiceLevelPage(lampTexts: testLampTexts, level: _level)));
    await t.tap(find.byKey(const Key('choice-option-0')));
    await t.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('practice-next')), findsOneWidget); // 仍停在第 1 题，等点「下一题」
  });

  testWidgets('随时可停不丢进度：回调已答题数，并从该题继续', (t) async {
    final seen = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: ChoiceLevelPage(lampTexts: testLampTexts, level: _level, onProgress: seen.add),
      ),
    );
    await t.tap(find.byKey(const Key('choice-option-0')));
    await t.pump();
    await t.tap(find.text('下一题'));
    await t.pump();
    expect(seen, [1]);
    await t.pumpWidget(
      MaterialApp(
        home: ChoiceLevelPage(lampTexts: testLampTexts, level: _level, initialIndex: 1),
      ),
    );
    expect(find.text('第 2 / 2 题'), findsOneWidget);
  });

  test('ChapterProgress.partial 序列化往返；做完该关即清除', () {
    const k = 'ch01-l1:t';
    final p = const ChapterProgress().withPartial(k, 2);
    expect(ChapterProgress.tryParse(p.toJson())!.partial, {k: 2});
    expect(p.withLessonStep(1, 1, 't').partial, isEmpty);
    expect(const ChapterProgress().toJson().contains('partial'), isFalse);
  });
}
