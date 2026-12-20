import 'support/lamp_texts_fixture.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/unlocked_storage.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

const _loader = ChoiceLevelLoader();

String _level({Object? answer = 1, List<String>? options, String type = 'choice'}) =>
    jsonEncode({
      'id': 't',
      'type': type,
      'title': '测试关',
      'texts': {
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
      'feedback': {'correct': '对', 'wrong': '再想想'},
      'questions': [
        {
          'prompt': '题',
          'options': options ?? ['甲', '乙'],
          'answer': answer,
        },
      ],
    });

Widget _entry() => MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('test-student'),
        storage: unlockedPhysicsStorage(UserId('test-student')),
        subject: SubjectCode.physics,
        learnData: Future.value(const {}),
        onExit: () {},
      ),
    );

void main() {
  group('登记表与全部关卡文件（新增数据文件会自动纳入本检查）', () {
    final index =
        _loader.parseIndex(File('assets/pep/g8a/data/levels.json').readAsStringSync());

    test('登记表非空，每条的文件存在且能解析', () {
      expect(index, isNotEmpty);
      for (final entry in index) {
        final file = File(entry.asset);
        expect(file.existsSync(), isTrue, reason: entry.asset);
        final level = _loader.parseLevel(file.readAsStringSync());
        expect(level.id, entry.id, reason: '登记 id 与文件 id 须一致');
        expect(level.questions.length, greaterThanOrEqualTo(5),
            reason: '${entry.id}：1★ 判定至少 5 题');
      }
    });

    test('第二章概念关数据：5 题，判题只认正确选项', () {
      final entry = index.firstWhere((e) => e.id == 'ch02-sound-concept');
      final level = _loader.parseLevel(File(entry.asset).readAsStringSync());
      expect(level.questions.length, 5);
      final q = level.questions.first;
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex);
      }
    });
  });

  group('格式错误时报出具体字段', () {
    test('正确格式可以解析', () {
      final level = _loader.parseLevel(_level());
      expect(level.questions.single.correctIndex, 1);
      expect(level.wrongFeedback, '再想想');
    });

    test('answer 越界或不是整数', () {
      expect(() => _loader.parseLevel(_level(answer: 2)),
          throwsA(isA<LevelFormatException>()));
      expect(() => _loader.parseLevel(_level(answer: '1')),
          throwsA(isA<LevelFormatException>()));
    });

    test('选项少于 2 项或有重复', () {
      expect(() => _loader.parseLevel(_level(options: ['甲'], answer: 0)),
          throwsA(isA<LevelFormatException>()));
      expect(() => _loader.parseLevel(_level(options: ['甲', '甲'])),
          throwsA(isA<LevelFormatException>()));
    });

    test('type 不是 choice', () {
      expect(() => _loader.parseLevel(_level(type: 'numeric')),
          throwsA(isA<LevelFormatException>()));
    });

    test('登记表 id 重复', () {
      final dup = jsonEncode({
        'levels': [
          {'id': 'a', 'entryLabel': 'A', 'asset': 'a.json'},
          {'id': 'a', 'entryLabel': 'B', 'asset': 'b.json'},
        ],
      });
      expect(() => _loader.parseIndex(dup),
          throwsA(isA<LevelFormatException>()));
    });
  });

  group('页面', () {
    testWidgets('入口按登记表显示数据关卡，进入后答对第一题', (tester) async {
      await tester.pumpWidget(_entry());
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('第二章 概念关：声音的产生与传播'), 100);
      await tester.ensureVisible(find.text('第二章 概念关：声音的产生与传播'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('第二章 概念关：声音的产生与传播'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceLevelPage), findsOneWidget);
      expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

      // 第一题标准答案为下标 1（见 assets/pep/g8a/data/ch02-sound-concept.json）。
      await tester.tap(find.byKey(const Key('choice-option-1')));
      await tester.pump();
      expect(find.textContaining('回答正确'), findsOneWidget);
    });

    testWidgets('选错给出追问，且只能作答一次', (tester) async {
      final level = _loader.parseLevel(_level());
      await tester.pumpWidget(MaterialApp(home: ChoiceLevelPage(lampTexts: testLampTexts, level: level)));
      await tester.tap(find.byKey(const Key('choice-option-0')));
      await tester.pump();
      expect(find.text('再想想'), findsOneWidget);

      await tester.tap(find.byKey(const Key('choice-option-1')),
          warnIfMissed: false);
      await tester.pump();
      expect(find.text('对'), findsNothing);

      await tester.tap(find.text('我知道了'));
      await tester.pump();
      expect(find.text('本关结束：答对 0 / 1'), findsOneWidget);
    });
  });
}
